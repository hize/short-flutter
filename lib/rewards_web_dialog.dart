import 'dart:async';

// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'design.dart';
import 'l10n/app_localizations.dart';
import 'reporting.dart';
import 'rewards_web_bridge.dart';

typedef RedeemRewards =
    Future<Map<String, dynamic>> Function(Map<String, Object?> payload);

final _rewardsPage = Uri.parse(
  'https://api.dramahill.com/html/hw/withdraw/id/withdraw_reward_dialog.html#amount=200',
);

Future<WebDialogAction?> showRewardsWebDialog(
  BuildContext context, {
  required RedeemRewards submit,
}) => Navigator.of(context, rootNavigator: true).push<WebDialogAction>(
  PageRouteBuilder<WebDialogAction>(
    settings: RouteSettings(name: ReportingPage.web.name),
    fullscreenDialog: true,
    opaque: false,
    barrierColor: const Color(0x80000000),
    pageBuilder: (_, _, _) =>
        _RewardsWebDialog(page: _rewardsPage, submit: submit),
  ),
);

const timerDialogRoute = 'timerActionDialog';

Future<WebDialogAction?> showTimerWebDialog(
  BuildContext context,
  Uri page,
  TimerWebRequest request,
) => Navigator.of(context, rootNavigator: true).push<WebDialogAction>(
  PageRouteBuilder<WebDialogAction>(
    settings: const RouteSettings(name: timerDialogRoute),
    fullscreenDialog: true,
    opaque: false,
    barrierColor: const Color(0x80000000),
    pageBuilder: (_, _, _) => _RewardsWebDialog(
      page: page,
      submit: (_) async => throw UnsupportedError('Use the timer Web bridge.'),
      timerRequest: request,
    ),
  ),
);

enum _PageState { loading, ready, failed }

class _RewardsWebDialog extends StatefulWidget {
  const _RewardsWebDialog({
    required this.page,
    required this.submit,
    this.timerRequest,
  });

  final Uri page;
  final RedeemRewards submit;
  final TimerWebRequest? timerRequest;

  @override
  State<_RewardsWebDialog> createState() => _RewardsWebDialogState();
}

class _RewardsWebDialogState extends State<_RewardsWebDialog> {
  late final WebViewController _controller;
  late final RewardsWebBridge _bridge;
  _PageState _state = _PageState.loading;
  Timer? _loadTimer;
  WebDialogAction? _action;
  bool _closing = false;
  bool _configured = false;
  int _loadAttempt = 0;

  @override
  void initState() {
    super.initState();
    _bridge = RewardsWebBridge(
      page: widget.page,
      submit: widget.submit,
      timerRequest: widget.timerRequest,
      onAction: (action) {
        if (widget.timerRequest != null && action.action == 'setpasteboard') {
          Clipboard.setData(ClipboardData(text: action.param0)).ignore();
        } else {
          _action = action;
        }
      },
      onClose: _close,
    );
    _controller = WebViewController();
    unawaited(_load());
  }

  Future<void> _configure() async {
    await _controller.setBackgroundColor(Colors.transparent);
    await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) =>
            request.isMainFrame && _bridge.allowsPage(request.url)
            ? NavigationDecision.navigate
            : NavigationDecision.prevent,
        onPageStarted: (url) {
          if (mounted && _state == _PageState.ready) {
            setState(() => _state = _PageState.loading);
            _startTimer(_loadAttempt);
          }
        },
        onPageFinished: (url) => unawaited(_installBridge(url)),
        onWebResourceError: (error) {
          if (error.isForMainFrame != false) _fail(_loadAttempt);
        },
        onHttpError: (error) {
          final uri = error.request?.uri;
          if (uri != null &&
              _bridge.allowsPage(
                uri.replace(fragment: widget.page.fragment).toString(),
              )) {
            _fail(_loadAttempt);
          }
        },
      ),
    );
    await _controller.addJavaScriptChannel(
      RewardsWebBridge.channelName,
      onMessageReceived: (message) {
        if (mounted &&
            !_closing &&
            _state == _PageState.ready &&
            ModalRoute.of(context)?.isCurrent == true) {
          unawaited(
            _bridge.receive(
              message.message,
              evaluate: _controller.runJavaScript,
            ),
          );
        }
      },
    );
    _configured = true;
  }

  Future<void> _load() async {
    final attempt = ++_loadAttempt;
    setState(() => _state = _PageState.loading);
    _startTimer(attempt);
    try {
      if (!_configured) await _configure();
      if (mounted && !_closing && attempt == _loadAttempt) {
        await _controller.loadRequest(widget.page);
      }
    } on Exception {
      _fail(attempt);
    }
  }

  void _startTimer(int attempt) {
    _loadTimer?.cancel();
    _loadTimer = Timer(const Duration(seconds: 20), () => _fail(attempt));
  }

  Future<void> _installBridge(String url) async {
    if (_state != _PageState.loading || !_bridge.allowsPage(url)) return;
    final attempt = _loadAttempt;
    if (!_bridge.bridgeEnabled) {
      _loadTimer?.cancel();
      if (mounted) setState(() => _state = _PageState.ready);
      return;
    }
    try {
      // Keep the page covered until the bridge replaces its preview fallback.
      final installed = await _controller.runJavaScriptReturningResult('''
(() => {
  const resumeWallet = ${_bridge.isTimerWallet} &&
    typeof _rendered !== 'undefined' && _rendered;
  const installed = ${_bridge.bootstrap.trim()};
  if (installed === 1) {
    const backdrop = document.querySelector('.bg-mask');
    if (backdrop) backdrop.style.backgroundColor = 'transparent';
    if (${widget.timerRequest != null}) {
      document.documentElement.style.backgroundColor = 'transparent';
      if (document.body) document.body.style.backgroundColor = 'transparent';
    }
    if (resumeWallet && typeof init === 'function') setTimeout(init, 100);
  }
  return installed;
})()
''');
      if (!mounted ||
          _closing ||
          attempt != _loadAttempt ||
          _state != _PageState.loading) {
        return;
      }
      if (installed == 1 || installed == '1') {
        _loadTimer?.cancel();
        setState(() => _state = _PageState.ready);
      } else {
        _fail(attempt);
      }
    } on Exception {
      _fail(attempt);
    }
  }

  void _fail(int attempt) {
    if (!mounted || _closing || attempt != _loadAttempt) return;
    _loadTimer?.cancel();
    setState(() => _state = _PageState.failed);
  }

  void _close() {
    if (!mounted || _closing || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _closing = true;
    _bridge.dispose();
    Navigator.of(context).pop(_action);
  }

  @override
  void dispose() {
    _loadTimer?.cancel();
    _bridge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final ready = _state == _PageState.ready;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                excluding: !ready,
                child: IgnorePointer(
                  ignoring: !ready,
                  child: Opacity(
                    opacity: ready ? 1 : 0,
                    child: WebViewWidget(controller: _controller),
                  ),
                ),
              ),
              if (!ready)
                Center(
                  child: _state == _PageState.failed
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Material(
                            color: night,
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    strings.webPageLoadFailed,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  const SizedBox(height: 12),
                                  PrimaryButton(strings.catalogRetry, () {
                                    unawaited(_load());
                                  }),
                                ],
                              ),
                            ),
                          ),
                        )
                      : const CircularProgressIndicator(color: lime),
                ),
              PositionedDirectional(
                top: 8,
                end: 8,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: _close,
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: const Color(0xb31b2939),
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
