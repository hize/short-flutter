import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show AppLifecycleState;

import 'package:shared_preferences/shared_preferences.dart';

typedef SendReports = Future<void> Function(List<Map<String, Object?>> events);

enum ReportingPage {
  home('home'),
  feed('feed'),
  settings('settings'),
  language('language'),
  task('task'),
  search('search'),
  playback('playback'),
  membership('membership'),
  about('about'),
  feedback('feedback'),
  myList('my_list'),
  watchHistory('watch_history'),
  privacyPolicy('privacy_policy'),
  userAgreement('user_agreement'),
  episodePicker('episode_picker'),
  episodeUnlock('episode_unlock'),
  web('web');

  const ReportingPage(this.wireName);
  final String wireName;

  String get timerScene => switch (this) {
    home => 'drama_home',
    feed => 'dramaFeed',
    settings => 'my',
    playback => 'player',
    watchHistory => 'dramaHistory',
    _ => wireName,
  };
}

enum _AppPhase { initial, foreground, background, detached }

class AppReporting {
  AppReporting(this._preferences, this._send) {
    _pending.addAll(_restore(_preferences.get(_storageKey)));
  }

  static const _storageKey = 'storyframe.reporting.v1';
  static const _queueLimit = 200;
  static const _batchSize = 10;
  static const _flushDelay = Duration(seconds: 10);
  static const _uploadTimeout = Duration(seconds: 20);
  static const _feedbackEvent = 'feedbackContent';
  static const _feedbackAction = 'click';
  static const _eventNames = {
    'enterFore',
    'enterBack',
    'terminate',
    'viewAppear',
  };
  static final _adEventName = RegExp(r'^[A-Za-z][A-Za-z0-9_]{0,63}$');
  static const _adActions = {'load', 'show'};
  static const _adContextKeys = {
    'scene',
    'rewardAd',
    'interstitialAd',
    'winAd',
    'info',
    'session',
    'clock',
    'code',
    'error',
  };
  static final _pageNames = {
    'launch',
    for (final page in ReportingPage.values) page.wireName,
  };

  final SharedPreferences _preferences;
  final SendReports _send;
  final _pending = <Map<String, Object?>>[];
  final _uptime = Stopwatch();
  _AppPhase _phase = _AppPhase.initial;
  String _page = 'launch';
  String? _previousPage;
  int _pageSession = 0;
  int _pageEnteredClock = 0;
  int _retrySeconds = 0;
  Timer? _scheduledFlush;
  Future<void>? _upload;
  Future<void>? _storageWrite;
  bool _storageDirty = false;
  bool _disposed = false;

  void start() {
    if (_disposed || _phase != _AppPhase.initial) return;
    _uptime.start();
    _pageSession = _nowSeconds();
    _phase = _AppPhase.foreground;
    _enqueue('enterFore');
    unawaited(flush());
  }

  void lifecycleChanged(AppLifecycleState state) {
    if (_disposed || _phase == _AppPhase.initial) return;
    switch (state) {
      case AppLifecycleState.resumed:
        if (_phase == _AppPhase.foreground) return;
        _phase = _AppPhase.foreground;
        _enqueue('enterFore');
        unawaited(flush());
      case AppLifecycleState.paused:
        if (_phase != _AppPhase.foreground) return;
        _phase = _AppPhase.background;
        _enqueue('enterBack');
        unawaited(flush());
      case AppLifecycleState.detached:
        terminate();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        break;
    }
  }

  void terminate() {
    if (_disposed ||
        _phase == _AppPhase.initial ||
        _phase == _AppPhase.detached) {
      return;
    }
    _phase = _AppPhase.detached;
    _enqueue('terminate');
    unawaited(flush());
  }

  void pageEntered(ReportingPage page) {
    if (_disposed ||
        _phase == _AppPhase.initial ||
        _phase == _AppPhase.detached ||
        _page == page.wireName) {
      return;
    }
    _previousPage = _page;
    _page = page.wireName;
    _pageSession = _nowSeconds();
    _pageEnteredClock = _uptime.elapsedMilliseconds;
    _enqueue('viewAppear');
    _schedulePageReports();
  }

  void adEvent(String event, String action, Map<String, Object?> context) {
    if (_disposed ||
        _phase == _AppPhase.initial ||
        _phase == _AppPhase.detached ||
        !_isAdEvent(event, action)) {
      return;
    }
    _enqueue(event, action: action, context: _adContext(context));
    _schedulePageReports();
  }

  bool submitFeedback({
    required String topic,
    required String content,
    String? email,
  }) {
    if (_disposed ||
        _phase == _AppPhase.initial ||
        _phase == _AppPhase.detached) {
      return false;
    }
    final context = _feedbackContext({
      'topic': topic,
      'content': content,
      'email': ?email,
    });
    if (context == null) return false;
    final accepted = _enqueue(
      _feedbackEvent,
      action: _feedbackAction,
      context: context,
    );
    if (accepted) unawaited(flush());
    return accepted;
  }

  Future<void> flush() {
    _scheduledFlush?.cancel();
    _scheduledFlush = null;
    if (_disposed || _pending.isEmpty) return Future<void>.value();
    return _upload ??= _uploadBatches().whenComplete(() {
      _upload = null;
      _schedulePageReports();
    });
  }

  Future<void> settle() async {
    while (true) {
      final write = _storageWrite;
      if (write == null) return;
      await write;
    }
  }

  void dispose() {
    _disposed = true;
    _scheduledFlush?.cancel();
    _scheduledFlush = null;
    _uptime.stop();
  }

  bool _enqueue(
    String event, {
    String action = 'lifecycle',
    Map<String, Object?> context = const {},
  }) {
    if (_pending.length >= _queueLimit) {
      var oldest = _pending.indexWhere(
        (pending) =>
            _isDisposableTelemetry(pending['event'], pending['action']),
      );
      if (oldest < 0 && !_isDisposableTelemetry(event, action)) {
        oldest = _pending.indexWhere(
          (pending) => pending['event'] != _feedbackEvent,
        );
      }
      if (oldest < 0) return false;
      _pending.removeAt(oldest);
    }
    final clock = _uptime.elapsedMilliseconds;
    _pending.add(
      Map.unmodifiable({
        'event': event,
        'action': action,
        'page': _page,
        'refer': ?_previousPage,
        'pageSession': _pageSession,
        'pageTime': (clock - _pageEnteredClock) ~/ 1000,
        'clock': clock,
        'localtime': _nowSeconds(),
        'context': context,
      }),
    );
    _persist();
    return true;
  }

  void _scheduleFlush(Duration delay) {
    _scheduledFlush?.cancel();
    _scheduledFlush = Timer(delay, () => unawaited(flush()));
  }

  void _schedulePageReports() {
    if (_disposed ||
        _phase != _AppPhase.foreground ||
        _pending.isEmpty ||
        _upload != null ||
        _retrySeconds > 0) {
      return;
    }
    if (_pending.length >= _batchSize) {
      _scheduleFlush(Duration.zero);
    } else if (_scheduledFlush == null) {
      _scheduleFlush(_flushDelay);
    }
  }

  Future<void> _uploadBatches() async {
    while (_pending.isNotEmpty && !_disposed) {
      final batch = List<Map<String, Object?>>.unmodifiable(
        _pending.take(_batchSize),
      );
      await settle();
      if (_disposed) return;

      try {
        await _send(batch).timeout(_uploadTimeout);
      } catch (_) {
        if (!_disposed && _phase == _AppPhase.foreground) {
          _retrySeconds = math.min(
            120,
            math.max(_flushDelay.inSeconds, _retrySeconds * 2),
          );
          _scheduleFlush(Duration(seconds: _retrySeconds));
        }
        return;
      }

      _pending.removeWhere(batch.contains);
      _retrySeconds = 0;
      _persist();
    }
    await settle();
  }

  void _persist() {
    _storageDirty = true;
    _storageWrite ??= _writePending().whenComplete(() {
      _storageWrite = null;
      if (_storageDirty) _persist();
    });
  }

  Future<void> _writePending() async {
    while (_storageDirty) {
      _storageDirty = false;
      try {
        await _preferences.setString(_storageKey, jsonEncode(_pending));
      } catch (_) {
        // Keep the in-memory queue available to flush or persist again.
      }
    }
  }

  static int _nowSeconds() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  static bool _isDisposableTelemetry(Object? event, Object? action) =>
      event != _feedbackEvent &&
      (action != 'lifecycle' || event == 'viewAppear');

  static bool _isAdEvent(Object? event, Object? action) =>
      event is String &&
      event != _feedbackEvent &&
      _adActions.contains(action) &&
      !_eventNames.contains(event) &&
      _adEventName.hasMatch(event);

  static Map<String, Object?> _adContext(Object? raw) {
    if (raw is! Map) return const {};
    final context = <String, Object?>{};
    for (final key in _adContextKeys) {
      final value = raw[key];
      if (value is String && value.length <= 2048 ||
          value is num && value.isFinite ||
          value is bool) {
        context[key] = value;
      }
    }
    return Map.unmodifiable(context);
  }

  static Map<String, Object?>? _feedbackContext(Object? raw) {
    if (raw is! Map) return null;
    final topic = raw['topic'];
    final content = raw['content'];
    final email = raw['email'];
    if (topic is! String ||
        content is! String ||
        (email != null && email is! String)) {
      return null;
    }
    final trimmedTopic = topic.trim();
    final trimmedContent = content.trim();
    final trimmedEmail = (email as String?)?.trim();
    if (trimmedTopic.isEmpty || trimmedContent.isEmpty) return null;
    return Map.unmodifiable({
      'topic': trimmedTopic,
      'content': trimmedContent,
      if (trimmedEmail != null && trimmedEmail.isNotEmpty)
        'email': trimmedEmail,
    });
  }

  static Iterable<Map<String, Object?>> _restore(Object? raw) sync* {
    if (raw is! String) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return;
    }
    if (decoded is! List) return;
    final start = math.max(0, decoded.length - _queueLimit);
    for (final item in decoded.skip(start)) {
      if (item is! Map<String, dynamic>) continue;
      final event = item['event'];
      final action = item['action'];
      final page = item['page'];
      final previous = item['refer'];
      if (!_pageNames.contains(page) ||
          item['pageSession'] is! int ||
          item['pageTime'] is! int ||
          item['clock'] is! int ||
          item['localtime'] is! int) {
        continue;
      }
      final context = switch (action) {
        _feedbackAction when event == _feedbackEvent => _feedbackContext(
          item['context'],
        ),
        'lifecycle' when _eventNames.contains(event) =>
          const <String, Object?>{},
        _ when _isAdEvent(event, action) => _adContext(item['context']),
        _ => null,
      };
      if (context == null) continue;
      yield Map.unmodifiable({
        'event': event,
        'action': action,
        'page': page,
        if (_pageNames.contains(previous)) 'refer': previous,
        'pageSession': item['pageSession'],
        'pageTime': item['pageTime'],
        'clock': item['clock'],
        'localtime': item['localtime'],
        'context': context,
      });
    }
  }
}
