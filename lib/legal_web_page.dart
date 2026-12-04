import 'dart:async';

// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'design.dart';
import 'l10n/app_localizations.dart';
import 'reporting.dart';

enum LegalDocument {
  terms('/terms.html', ReportingPage.userAgreement),
  privacy('/privacy.html', ReportingPage.privacyPolicy);

  const LegalDocument(this._path, this.reportingPage);

  final String _path;
  final ReportingPage reportingPage;

  Uri get url => Uri.https('shortplaylets.com', _path);

  String title(AppLocalizations strings) => switch (this) {
    LegalDocument.terms => strings.profileTerms,
    LegalDocument.privacy => strings.profilePrivacyPolicy,
  };

  void open(BuildContext context) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          settings: RouteSettings(name: reportingPage.name),
          builder: (_) => LegalWebPage(document: this),
        ),
      ),
    );
  }
}

enum _LoadState { loading, ready, failed }

class LegalWebPage extends StatefulWidget {
  const LegalWebPage({super.key, required this.document});

  final LegalDocument document;

  @override
  State<LegalWebPage> createState() => _LegalWebPageState();
}

class _LegalWebPageState extends State<LegalWebPage> {
  WebViewController? _controller;
  Timer? _timeout;
  Uri? _loadingPage;
  _LoadState _state = _LoadState.loading;
  int _loadAttempt = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  bool _isCurrent(int attempt) => mounted && attempt == _loadAttempt;

  static bool _isHttps(Uri? uri) =>
      uri != null &&
      uri.scheme == 'https' &&
      uri.host.isNotEmpty &&
      uri.userInfo.isEmpty;

  Future<void> _load() async {
    final attempt = ++_loadAttempt;
    _timeout?.cancel();
    setState(() {
      _controller = null;
      _loadingPage = widget.document.url;
      _state = _LoadState.loading;
    });
    if (WebViewPlatform.instance == null) {
      _fail(attempt);
      return;
    }

    _startTimeout(attempt);
    try {
      final controller = WebViewController();
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (_isHttps(Uri.tryParse(request.url))) {
              return NavigationDecision.navigate;
            }
            if (request.isMainFrame && _state == _LoadState.loading) {
              _fail(attempt);
            }
            return NavigationDecision.prevent;
          },
          onPageStarted: (url) {
            if (!_isCurrent(attempt) || _state == _LoadState.failed) return;
            final page = Uri.tryParse(url);
            if (!_isHttps(page)) return;
            setState(() {
              _loadingPage = page;
              _state = _LoadState.loading;
            });
            _startTimeout(attempt);
          },
          onPageFinished: (url) {
            if (!_isCurrent(attempt) ||
                _state != _LoadState.loading ||
                Uri.tryParse(url)?.removeFragment() !=
                    _loadingPage?.removeFragment()) {
              return;
            }
            _timeout?.cancel();
            setState(() => _state = _LoadState.ready);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame != false) _fail(attempt);
          },
          onHttpError: (error) {
            if (error.request?.uri.removeFragment() ==
                _loadingPage?.removeFragment()) {
              _fail(attempt);
            }
          },
        ),
      );
      if (!_isCurrent(attempt) || _state != _LoadState.loading) return;
      setState(() => _controller = controller);
      await controller.loadRequest(widget.document.url);
    } on Exception {
      _fail(attempt);
    }
  }

  void _startTimeout(int attempt) {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 20), () => _fail(attempt));
  }

  void _fail(int attempt) {
    if (!_isCurrent(attempt)) return;
    _timeout?.cancel();
    setState(() => _state = _LoadState.failed);
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final ready = _state == _LoadState.ready;
    return Scaffold(
      appBar: AppBar(title: Text(widget.document.title(strings))),
      body: SafeArea(
        top: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_controller case final controller?)
              ExcludeSemantics(
                excluding: !ready,
                child: IgnorePointer(
                  ignoring: !ready,
                  child: WebViewWidget(
                    key: ObjectKey(controller),
                    controller: controller,
                  ),
                ),
              ),
            if (!ready)
              ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Center(
                  child: _state == _LoadState.loading
                      ? const CircularProgressIndicator()
                      : Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                strings.webPageLoadFailed,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 12),
                              PrimaryButton(
                                strings.catalogRetry,
                                () => unawaited(_load()),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
