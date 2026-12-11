import 'dart:async';

import 'package:flutter/foundation.dart';
// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design.dart';
import 'l10n/app_localizations.dart';
import 'ndp.dart';
import 'rewards_web_dialog.dart';
import 'rewarded_ads.dart';
import 'timer_actions_api.dart';

class TimerActionPresenter {
  TimerActionPresenter(this.api, this._showAd, this._goHome);

  final TimerActionsApi api;
  final ShowRewardedAd _showAd;
  final VoidCallback _goHome;
  final Set<String> _openedPackets = {};
  bool _busy = false;

  Future<void> enter(
    BuildContext context,
    String scene,
    bool Function() isCurrent,
  ) async {
    try {
      final info = await api.pageInfo(scene);
      final action = info.autoAction;
      if (context.mounted && isCurrent() && action != null) {
        await run(context, action, isCurrent);
      }
    } catch (_) {
      // Timer information is independent of page availability.
    }
  }

  Future<void> withdraw(BuildContext context, bool Function() isCurrent) async {
    try {
      final info = await api.pageInfo('task');
      final action = info.withdrawAction;
      if (context.mounted && isCurrent() && action != null) {
        await run(context, action, isCurrent);
      }
    } catch (_) {
      // The balance remains available when there is no withdrawal action.
    }
  }

  Future<void> run(
    BuildContext context,
    TimerAction action,
    bool Function() isCurrent,
  ) async {
    if (_busy || !context.mounted || !isCurrent()) return;
    _busy = true;
    try {
      await _perform(context, action, isCurrent);
    } catch (_) {
      // Unavailable actions should leave the current page usable.
    } finally {
      _busy = false;
    }
  }

  Future<void> _perform(
    BuildContext context,
    TimerAction action,
    bool Function() isCurrent,
  ) async {
    switch (action.kind) {
      case TimerActionKind.redPacket:
        await _redPacket(context, action.argument, isCurrent);
      case TimerActionKind.webDialog:
        if (kIsWeb ||
            (defaultTargetPlatform != TargetPlatform.iOS &&
                defaultTargetPlatform != TargetPlatform.android)) {
          return;
        }
        final page = NdpClient.origin.resolve(action.argument);
        if (page.scheme != 'https' ||
            page.host.isEmpty ||
            page.authority.contains('@')) {
          return;
        }
        final result = await showTimerWebDialog(context, page, api.webRequest);
        if (!context.mounted || !isCurrent() || result == null) return;
        final next = TimerAction.parse(
          result.action,
          result.param0,
          result.param1,
        );
        if (next != null) await _perform(context, next, isCurrent);
      case TimerActionKind.home:
        _goHome();
      case TimerActionKind.rate:
      case TimerActionKind.review:
        const review = MethodChannel('shortflick/review');
        await review.invokeMethod<void>(
          action.kind == TimerActionKind.rate ? 'rate' : 'review',
          const String.fromEnvironment('SHORTFLICK_IOS_APP_STORE_ID'),
        );
      case TimerActionKind.copy:
        await Clipboard.setData(ClipboardData(text: action.argument));
    }
  }

  Future<void> _redPacket(
    BuildContext context,
    String id,
    bool Function() isCurrent,
  ) async {
    if (_openedPackets.contains(id)) return;
    final packet = await api.readPacket(id);
    if (packet == null || !context.mounted || !isCurrent()) return;

    var ad = const <String, Object?>{};
    if (!packet.skipDialog) {
      final watch = await showDialog<bool>(
        context: context,
        routeSettings: const RouteSettings(name: timerDialogRoute),
        barrierDismissible: false,
        builder: (context) {
          final strings = AppLocalizations.of(context);
          return AlertDialog(
            scrollable: true,
            icon: Icon(Icons.redeem_rounded, color: Palette(context).accent),
            title: Text(packet.title ?? strings.navigationRewards),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(packet.cancel ?? strings.playerCancelReward),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(packet.claim ?? strings.playerClaimReward),
              ),
            ],
          );
        },
      );
      if (watch == null || !context.mounted || !isCurrent()) return;
      if (watch) {
        try {
          ad = await _showAd();
        } catch (_) {
          // The open request is still required if the ad cannot be shown.
        }
      }
    }

    final reward = await api.openPacket(packet, ad);
    if (reward == null) return;
    _openedPackets.add(id);
    if (!context.mounted || !isCurrent()) return;
    await showDialog<void>(
      context: context,
      routeSettings: const RouteSettings(name: timerDialogRoute),
      barrierDismissible: false,
      builder: (context) => _RewardResult(reward),
    );
  }
}

class _RewardResult extends StatefulWidget {
  const _RewardResult(this.reward);

  final String reward;

  @override
  State<_RewardResult> createState() => _RewardResultState();
}

class _RewardResultState extends State<_RewardResult> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: Icon(Icons.check_circle_outline, color: Palette(context).accent),
    title: Text(widget.reward, textAlign: TextAlign.center),
  );
}
