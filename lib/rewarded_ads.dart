import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:secmtp_sdk/at_init.dart';
import 'package:secmtp_sdk/at_interstitial.dart';
import 'package:secmtp_sdk/at_interstitial_response.dart';
import 'package:secmtp_sdk/at_listener.dart';
import 'package:secmtp_sdk/at_rewarded.dart';
import 'package:secmtp_sdk/at_rewarded_response.dart';

import 'startup_configuration.dart';

enum RewardedAdResult { completed, loadFailed, incomplete }

typedef ShowRewardedAd = Future<RewardedAdResult> Function();
typedef AdEventReporter =
    void Function(String event, String action, Map<String, Object?> context);

const _loadTimeout = Duration(seconds: 10);
const _setupTimeout = Duration(seconds: 20);
const _showTimeout = Duration(minutes: 3);

class TopOnRewardedAds {
  TopOnRewardedAds({
    required Future<StartupConfiguration> startupConfiguration,
    AdEventReporter? onEvent,
  }) : _startupConfiguration = startupConfiguration,
       _onEvent = onEvent;

  static const _mixChannel = MethodChannel('com.shortflick.playlets/topon_mix');
  static const _ios = (
    appId: String.fromEnvironment('STORYFRAME_TOPON_IOS_APP_ID'),
    appKey: String.fromEnvironment('STORYFRAME_TOPON_IOS_APP_KEY'),
    rewarded: String.fromEnvironment(
      'STORYFRAME_TOPON_IOS_REWARDED_PLACEMENT_ID',
    ),
    interstitial: String.fromEnvironment(
      'STORYFRAME_TOPON_IOS_INTERSTITIAL_PLACEMENT_ID',
    ),
  );
  static const _android = (
    appId: String.fromEnvironment('STORYFRAME_TOPON_ANDROID_APP_ID'),
    appKey: String.fromEnvironment('STORYFRAME_TOPON_ANDROID_APP_KEY'),
    rewarded: String.fromEnvironment(
      'STORYFRAME_TOPON_ANDROID_REWARDED_PLACEMENT_ID',
    ),
    interstitial: String.fromEnvironment(
      'STORYFRAME_TOPON_ANDROID_INTERSTITIAL_PLACEMENT_ID',
    ),
  );

  final Future<StartupConfiguration> _startupConfiguration;
  final AdEventReporter? _onEvent;
  bool _initialized = false;
  bool _busy = false;

  Future<RewardedAdResult> show() async {
    if (kIsWeb || _busy) return RewardedAdResult.incomplete;
    final platform = defaultTargetPlatform;
    final config = switch (platform) {
      TargetPlatform.iOS => _ios,
      TargetPlatform.android => _android,
      _ => null,
    };
    if (config == null || config.appId.isEmpty || config.appKey.isEmpty) {
      return RewardedAdResult.incomplete;
    }

    _busy = true;
    try {
      final startup = await _startupConfiguration;
      final rewarded = startup.rewardedPlacement ?? config.rewarded;
      final interstitial = startup.interstitialPlacement ?? config.interstitial;
      if (rewarded == interstitial) return RewardedAdResult.incomplete;

      if (!_initialized) {
        final sdk = ATInitManger;
        // The Android plugin applies these settings without sending a reply.
        sdk.setLogEnabled(logEnabled: false).ignore();
        if (kDebugMode) {
          sdk.setChannelStr(channelStr: 'dev').ignore();
        }
        final result = await sdk
            .initSDK(appidStr: config.appId, appidkeyStr: config.appKey)
            .timeout(_setupTimeout);
        if (platform == TargetPlatform.iOS && result != 'succeed') {
          return RewardedAdResult.incomplete;
        }
        if (platform == TargetPlatform.android) {
          await sdk.start().timeout(_setupTimeout);
        }
        _initialized = true;
      }
      return await _showMix(rewarded, interstitial);
    } catch (_) {
      return RewardedAdResult.incomplete;
    } finally {
      _busy = false;
    }
  }

  Future<RewardedAdResult> _showMix(
    String rewarded,
    String interstitial,
  ) async {
    final candidates = [
      if (rewarded.isNotEmpty)
        _AdCandidate(_AdFormat.rewarded, rewarded, _onEvent),
      if (interstitial.isNotEmpty)
        _AdCandidate(_AdFormat.interstitial, interstitial, _onEvent),
    ];
    try {
      final ready = (await Future.wait(
        candidates.map((ad) => ad.prepare()),
      )).whereType<_AdCandidate>().toList();
      if (ready.isEmpty) return RewardedAdResult.loadFailed;
      if (ready.length == 1) return await ready.single.display();

      String? placement;
      try {
        placement = await _mixChannel
            .invokeMethod<String>('pickWinner', {
              'placements': [rewarded, interstitial],
            })
            .timeout(_loadTimeout);
      } catch (_) {
        return RewardedAdResult.incomplete;
      }
      if (placement != rewarded && placement != interstitial) {
        return RewardedAdResult.incomplete;
      }
      final winner = ready.firstWhere((ad) => ad.placement == placement);
      _onEvent?.call('MixBidding', 'show', {
        'scene': 'drama',
        'rewardAd': rewarded,
        'interstitialAd': interstitial,
        'winAd': winner.format == _AdFormat.rewarded
            ? 'bidingRewardAd'
            : 'bidingInterstitialAd',
      });
      return await winner.display();
    } finally {
      await Future.wait(candidates.map((ad) => ad.dispose()));
    }
  }
}

enum _AdFormat {
  rewarded('RewardedVideo', 'show'),
  interstitial('Interstitial', 'load');

  const _AdFormat(this.label, this.reportAction);

  final String label;
  final String reportAction;
}

enum _AdSignal {
  loaded,
  loadFailed,
  shown,
  ended,
  clicked,
  rewarded,
  rewardedAgain,
  closed,
  showFailed,
}

class _AdCandidate {
  _AdCandidate(this.format, this.placement, this._onEvent);

  static const _fields = {
    'id': 'request_id',
    'source_id': 'adsource_id',
    'network_firm_id': 'network_firm_id',
    'sdk': 'network_name',
    'cpm': 'adsource_price',
    'currency': 'currency',
    'ecpmPrecision': 'precision',
    'ecpm_level': 'ecpm_level',
    'bidding_type': 'is_header_bidding',
    'PublisherRevenue': 'publisher_revenue',
    'adsource_price': 'adsource_price',
    'AdsourceId': 'adsource_id',
    'AdsourceIndex': 'adsource_index',
    'ShowId': 's_id',
    'Country': 'country',
    'PlacementId': 'network_placement_id',
    'PlacementType': 'placement_type',
    'segment_id': 'segment_id',
    'Channel': 'channel',
  };
  static final _sdkErrorCode = RegExp(
    r'\bcode["\s]*[:=]\s*"?(-?\d+)',
    caseSensitive: false,
  );

  final _AdFormat format;
  final String placement;
  final AdEventReporter? _onEvent;
  final _clock = Stopwatch()..start();
  final _loaded = Completer<bool>();
  final _closed = Completer<bool>();
  late final String _session = _createSession();
  StreamSubscription<Object?>? _events;
  bool _loading = false;
  bool _presenting = false;
  bool _shown = false;
  bool _rewarded = false;
  bool _active = true;

  bool get _isRewarded => format == _AdFormat.rewarded;

  Future<_AdCandidate?> prepare() async {
    _events = _isRewarded
        ? ATListenerManager.rewardedVideoEventHandler.listen(_rewardedCallback)
        : ATListenerManager.interstitialEventHandler.listen(
            _interstitialCallback,
          );
    try {
      return await _prepare().timeout(_loadTimeout) ? this : null;
    } catch (error) {
      if (_loading) _finishLoad(false, const {}, error.toString());
      return null;
    }
  }

  Future<bool> _prepare() async {
    final ready = _isRewarded
        ? await ATRewardedManager.rewardedVideoReady(placementID: placement)
        : await ATInterstitialManager.hasInterstitialAdReady(
            placementID: placement,
          );
    if (!_active || ready) return _active && ready;
    _loading = true;
    _report('startRequest', {}, action: 'load');
    final load = _isRewarded
        ? ATRewardedManager.loadRewardedVideo(
            placementID: placement,
            extraMap: const <String, Object>{},
          )
        : ATInterstitialManager.loadInterstitialAd(
            placementID: placement,
            extraMap: const <String, Object>{},
          );
    unawaited(
      load.then<void>(
        (_) {},
        onError: (Object error) => _finishLoad(false, {}, error.toString()),
      ),
    );
    return _loaded.future;
  }

  Future<RewardedAdResult> display() async {
    _presenting = true;
    final shown = _isRewarded
        ? ATRewardedManager.showRewardedVideoWithShowConfig(
            placementID: placement,
            sceneID: '',
            showCustomExt: _session,
          )
        : ATInterstitialManager.showInterstitialAdWithShowConfig(
            placementID: placement,
            sceneID: '',
            showCustomExt: _session,
          );
    unawaited(
      shown.then<void>(
        (_) {},
        onError: (Object error) => _failShow({}, error.toString()),
      ),
    );
    final completed = await _closed.future.timeout(
      _showTimeout,
      onTimeout: () {
        _failShow({}, 'Ad display timed out.');
        return false;
      },
    );
    return completed ? RewardedAdResult.completed : RewardedAdResult.incomplete;
  }

  void _rewardedCallback(ATRewardResponse event) {
    if (event.placementID != placement) return;
    final signal = switch (event.rewardStatus) {
      RewardedStatus.rewardedVideoDidFinishLoading => _AdSignal.loaded,
      RewardedStatus.rewardedVideoDidFailToLoad =>
        // The iOS plugin also uses the load-failure callback for playback errors.
        _presenting ? _AdSignal.showFailed : _AdSignal.loadFailed,
      RewardedStatus.rewardedVideoDidStartPlaying ||
      RewardedStatus.rewardedVideoDidAgainStartPlaying => _AdSignal.shown,
      RewardedStatus.rewardedVideoDidEndPlaying ||
      RewardedStatus.rewardedVideoDidAgainEndPlaying => _AdSignal.ended,
      RewardedStatus.rewardedVideoDidClick ||
      RewardedStatus.rewardedVideoDidAgainClick => _AdSignal.clicked,
      RewardedStatus.rewardedVideoDidRewardSuccess => _AdSignal.rewarded,
      RewardedStatus.rewardedVideoDidAgainRewardSuccess =>
        _AdSignal.rewardedAgain,
      RewardedStatus.rewardedVideoDidClose => _AdSignal.closed,
      RewardedStatus.rewardedVideoDidFailToPlay ||
      RewardedStatus.rewardedVideoDidAgainFailToPlay => _AdSignal.showFailed,
      _ => null,
    };
    if (signal != null) _receive(signal, event.extraMap, event.requestMessage);
  }

  void _interstitialCallback(ATInterstitialResponse event) {
    if (event.placementID != placement) return;
    final signal = switch (event.interstatus) {
      InterstitialStatus.interstitialAdDidFinishLoading => _AdSignal.loaded,
      InterstitialStatus.interstitialAdFailToLoadAD => _AdSignal.loadFailed,
      InterstitialStatus.interstitialDidShowSucceed => _AdSignal.shown,
      InterstitialStatus.interstitialAdDidClick => _AdSignal.clicked,
      InterstitialStatus.interstitialAdDidClose => _AdSignal.closed,
      InterstitialStatus.interstitialFailedToShow ||
      InterstitialStatus.interstitialDidFailToPlayVideo => _AdSignal.showFailed,
      _ => null,
    };
    if (signal != null) _receive(signal, event.extraMap, event.requestMessage);
  }

  void _receive(_AdSignal signal, Map extra, String message) {
    if (!_active) return;
    switch (signal) {
      case _AdSignal.loaded:
        _finishLoad(true, extra);
        return;
      case _AdSignal.loadFailed:
        _finishLoad(false, extra, message);
        return;
      default:
        break;
    }
    if (!_presenting || _closed.isCompleted) return;
    final reportedSession = extra['show_custom_ext'];
    if (reportedSession is String &&
        reportedSession.isNotEmpty &&
        reportedSession != _session) {
      return;
    }
    switch (signal) {
      case _AdSignal.shown:
        _shown = true;
        _report(
          _isRewarded ? 'onRewardedVideoAdPlayStart' : 'onInterstitialAdShow',
          extra,
        );
      case _AdSignal.ended:
        _report('onRewardedVideoAdPlayEnd', extra);
      case _AdSignal.clicked:
        _report(
          _isRewarded
              ? 'onRewardedVideoAdPlayClicked'
              : 'onInterstitialAdClicked',
          extra,
        );
      case _AdSignal.rewarded:
      case _AdSignal.rewardedAgain:
        _rewarded = true;
        _report(
          signal == _AdSignal.rewarded
              ? 'onRewardVerify'
              : 'onRewardedSuccessRetry',
          extra,
        );
      case _AdSignal.closed:
        _report(
          _isRewarded ? 'onRewardedVideoAdClosed' : 'onInterstitialAdClose',
          extra,
        );
        _closed.complete(_isRewarded ? _rewarded : _shown);
      case _AdSignal.showFailed:
        _failShow(extra, message, sdkCallback: true);
      case _AdSignal.loaded:
      case _AdSignal.loadFailed:
        break;
    }
  }

  void _finishLoad(bool ready, Map extra, [String? error]) {
    if (!_active || !_loading || _loaded.isCompleted) return;
    final event = switch ((format, ready)) {
      (_AdFormat.rewarded, true) => 'onRewardVideoAdLoad',
      (_AdFormat.rewarded, false) => 'onError',
      (_AdFormat.interstitial, true) => 'onInterstitialAdLoaded',
      (_AdFormat.interstitial, false) => 'onInterstitialFullLoadFail',
    };
    _report(event, extra, error: error);
    _loaded.complete(ready);
  }

  void _failShow(Map extra, String error, {bool sdkCallback = false}) {
    if (!_active || _closed.isCompleted) return;
    _report(
      _isRewarded && sdkCallback ? 'onVideoError' : 'onAdShowFail',
      extra,
      error: error,
    );
    _closed.complete(false);
  }

  void _report(String event, Map extra, {String? action, String? error}) {
    final callback = _onEvent;
    if (callback == null) return;
    final info = <String, Object?>{
      'adunit_id': placement,
      'adunit_format': format.label,
      if (_isRewarded) 'rewardState': _rewarded ? 1 : 0,
      for (final field in _fields.entries)
        field.key: ?_scalar(extra[field.value]),
    };
    if (extra['scenario_id'] case final String scene when scene.isNotEmpty) {
      info['scenario_id'] = scene;
    }
    if (extra['ext_info'] case {'NetworkName': final String name}) {
      info['sdk'] = name;
    }
    callback(event, action ?? format.reportAction, {
      'info': jsonEncode(info),
      'session': _session,
      'clock': _clock.elapsedMilliseconds / 1000,
      if (error != null && error.isNotEmpty) 'error': error,
      'code':
          ?(_scalar(extra['error_code']) ??
          int.tryParse(_sdkErrorCode.firstMatch(error ?? '')?.group(1) ?? '')),
    });
  }

  static Object? _scalar(Object? value) => switch (value) {
    String() || bool() => value,
    num() when value.isFinite => value,
    _ => null,
  };

  static String _createSession() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> dispose() async {
    _active = false;
    if (!_loaded.isCompleted) _loaded.complete(false);
    await _events?.cancel();
  }
}
