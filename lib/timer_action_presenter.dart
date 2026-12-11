import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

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
        barrierColor: const Color(0x990a1320),
        builder: (context) => _RedPacketPrompt(packet),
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
      useSafeArea: false,
      barrierDismissible: false,
      barrierColor: const Color(0x660a1320),
      builder: (context) => _RewardResult(reward),
    );
  }
}

class _RedPacketPrompt extends StatelessWidget {
  const _RedPacketPrompt(this.packet);

  final RedPacket packet;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final palette = Palette(context);
    return Dialog(
      semanticsRole: SemanticsRole.alertDialog,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      constraints: const BoxConstraints(maxWidth: 336),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(gradient: rewardsGradient),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PositionedDirectional(
                    top: -78,
                    end: -48,
                    child: Container(
                      width: 232,
                      height: 232,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: lime.withValues(alpha: .18)),
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: lime.withValues(alpha: .12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 12,
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: lime,
                          ),
                          child: SizedBox.square(
                            dimension: 54,
                            child: Icon(
                              Icons.redeem_rounded,
                              size: 28,
                              color: ink,
                            ),
                          ),
                        ),
                        Semantics(
                          namesRoute: true,
                          header: true,
                          child: Text(
                            packet.title ?? strings.navigationRewards,
                            textAlign: TextAlign.center,
                            style: heading(40).copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      backgroundColor: lime,
                      foregroundColor: ink,
                      textStyle: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: Text(
                      packet.claim ?? strings.playerClaimReward,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: palette.muted,
                    ),
                    child: Text(
                      packet.cancel ?? strings.playerCancelReward,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    return Dialog(
      semanticsRole: SemanticsRole.alertDialog,
      alignment: Alignment.center,
      insetPadding: EdgeInsets.symmetric(
        horizontal: math.max(24, math.max(safe.left, safe.right)),
        vertical: math.max(18, math.max(safe.top, safe.bottom)),
      ),
      constraints: const BoxConstraints(maxWidth: 304),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      backgroundColor: night,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: DecoratedBox(
          decoration: const BoxDecoration(gradient: rewardsGradient),
          child: Stack(
            children: [
              PositionedDirectional(
                end: -46,
                bottom: -67,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: lime.withValues(alpha: .18)),
                  ),
                  child: const SizedBox.square(dimension: 156),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 22,
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 14,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: lime,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: 46,
                          child: Icon(
                            Icons.check_rounded,
                            size: 26,
                            color: ink,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Semantics(
                          namesRoute: true,
                          child: Text(
                            widget.reward,
                            textAlign: TextAlign.center,
                            style: heading(29).copyWith(color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
