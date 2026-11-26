import 'dart:convert';
import 'dart:math';

class WebDialogAction {
  const WebDialogAction({
    required this.action,
    required this.param0,
    required this.param1,
  });

  final String action;
  final String param0;
  final String param1;
}

class RewardsWebBridge {
  RewardsWebBridge({
    required Uri page,
    required Future<Map<String, dynamic>> Function(Map<String, Object?>) submit,
    required void Function(WebDialogAction) onAction,
    required void Function() onClose,
  }) : _page = page,
       _params = _readParams(page),
       _submit = submit,
       _onAction = onAction,
       _onClose = onClose,
       _nonce = _newNonce();

  static const channelName = 'ShortFlickWeb';
  static const _host = 'api.dramahill.com';
  static const _path = '/html/hw/withdraw/id/withdraw_reward_dialog.html';
  static const _submitPath = 'overseas/users/money/withdraw-v8/public';
  static const _walletTypes = {'OVO', 'DANA', 'SHOPEEPAY'};
  static const _paymentKeys = {
    'type',
    'method',
    'name',
    'document_id',
    'account',
    'account_type',
    'amount',
    'privilege',
  };
  static final _phone = RegExp(r'^08[0-9]{7,12}$');
  static final _fullName = RegExp(r"^[a-zA-Z .'-]+$");
  static final _amount = RegExp(r'^[1-9][0-9]{0,8}$');
  static final _actionName = RegExp(r'^[a-zA-Z][a-zA-Z0-9_-]{0,63}$');
  static final _callbackId = RegExp(r'^cb_[1-9][0-9]{0,8}$');

  final Uri _page;
  final Map<String, String> _params;
  final Future<Map<String, dynamic>> Function(Map<String, Object?>) _submit;
  final void Function(WebDialogAction) _onAction;
  final void Function() _onClose;
  final String _nonce;
  bool _disposed = false;
  bool _submitted = false;
  bool _actionSent = false;

  bool allowsPage(String url) {
    final candidate = Uri.tryParse(url);
    return candidate != null &&
        _isRewardsPage(candidate) &&
        candidate.fragment == _page.fragment;
  }

  String get bootstrap =>
      '''
(() => {
  const expected = new URL(${_javascriptString(_page.toString())}).href;
  if (window.top !== window || window.location.href !== expected) return 0;
  const channel = window.$channelName;
  if (!channel || typeof channel.postMessage !== 'function') return 0;
  if (Object.prototype.hasOwnProperty.call(window, '__shortFlickRewardsResult')) return 0;

  const nonce = ${_javascriptString(_nonce)};
  const send = channel.postMessage.bind(channel);
  const pending = new Map();
  const error = () => new Error('Request unavailable.');
  let counter = 0;

  const dispatch = (method, fields = {}) => {
    send(JSON.stringify({ nonce, method, ...fields }));
  };

  const settle = (token, id, ok, result) => {
    if (token !== nonce || window.location.href !== expected) return 0;
    const request = pending.get(id);
    if (!request) return 0;
    pending.delete(id);
    clearTimeout(request.timer);
    if (!ok) {
      request.reject(error());
    } else {
      try {
        request.resolve(JSON.parse(result));
      } catch (_) {
        request.reject(error());
      }
    }
    return 1;
  };

  Object.defineProperties(window, {
    __shortFlickRewardsResult: { value: settle },
    Android: { value: Object.freeze({
      doAction: (action, param0, param1) => {
        dispatch('doAction', { action, param0, param1 });
      },
      close: () => dispatch('close'),
    }) },
    nativeHttp: { value: Object.freeze({
      post: (url, body) => new Promise((resolve, reject) => {
        if (url !== '$_submitPath' || pending.size !== 0) {
          reject(error());
          return;
        }
        const callbackId = 'cb_' + (++counter);
        const timer = setTimeout(() => settle(nonce, callbackId, false, ''), 25000);
        pending.set(callbackId, { resolve, reject, timer });
        try {
          dispatch('POST', { callbackId, url, body });
        } catch (_) {
          settle(nonce, callbackId, false, '');
        }
      }),
    }) },
  });
  return 1;
})()
''';

  Future<void> receive(
    String message, {
    required Future<void> Function(String) evaluate,
  }) async {
    if (_disposed || message.length > 8192) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(message);
    } on FormatException {
      return;
    }
    if (decoded is! Map<String, dynamic> || decoded['nonce'] != _nonce) return;

    switch (decoded['method']) {
      case 'doAction':
        _dispatchAction(decoded);
      case 'close':
        dispose();
        _onClose();
      case 'POST':
        final id = decoded['callbackId'];
        if (id is String && _callbackId.hasMatch(id)) {
          await _post(decoded, id, evaluate);
        }
    }
  }

  void _dispatchAction(Map<String, dynamic> message) {
    final action = _params['action'];
    final param0 = _params['param0'] ?? '';
    final param1 = _params['param1'] ?? '';
    if (_actionSent ||
        action == null ||
        !_actionName.hasMatch(action) ||
        message['action'] != action ||
        message['param0'] != param0 ||
        message['param1'] != param1) {
      return;
    }
    _actionSent = true;
    _onAction(WebDialogAction(action: action, param0: param0, param1: param1));
  }

  Future<void> _post(
    Map<String, dynamic> message,
    String id,
    Future<void> Function(String) evaluate,
  ) async {
    final body = message['body'];
    String? encodedResponse;
    if (!_submitted &&
        message['url'] == _submitPath &&
        body is Map<String, dynamic> &&
        _validPayload(body)) {
      _submitted = true;
      try {
        encodedResponse = jsonEncode(await _submit(Map.unmodifiable(body)));
      } catch (_) {
        // Reject without exposing transport details or payment data to the page.
      }
    }
    if (_disposed) return;
    try {
      await evaluate(
        'window.__shortFlickRewardsResult('
        '${_javascriptString(_nonce)}, ${_javascriptString(id)}, '
        '${encodedResponse != null}, ${_javascriptString(encodedResponse ?? '')});',
      );
    } catch (_) {
      // The modal may have been dismissed while the request was completing.
    }
  }

  bool _validPayload(Map<String, dynamic> body) {
    if (body.length != _paymentKeys.length ||
        !body.keys.every(_paymentKeys.contains) ||
        body['type'] != 'diamond' ||
        body['amount'] != _params['amount'] ||
        body['privilege'] != _privilege(_params)) {
      return false;
    }
    final type = body['account_type'];
    final account = body['account'];
    final name = body['name'];
    return _walletTypes.contains(type) &&
        body['method'] == type &&
        account is String &&
        _phone.hasMatch(account) &&
        body['document_id'] == account &&
        name is String &&
        name.length >= 5 &&
        name.length <= 128 &&
        name == name.trim() &&
        _fullName.hasMatch(name) &&
        name.contains(' ') &&
        name.split(' ').every((part) => part.length >= 2);
  }

  void dispose() => _disposed = true;

  static bool _isRewardsPage(Uri page) =>
      page.scheme == 'https' &&
      page.host == _host &&
      page.port == 443 &&
      !page.authority.contains('@') &&
      page.path == _path &&
      !page.hasQuery &&
      page.hasFragment;

  static Map<String, String> _readParams(Uri page) {
    if (!_isRewardsPage(page)) {
      throw ArgumentError('Expected the trusted rewards page.');
    }
    final params = <String, String>{};
    for (final field in page.fragment.split('&')) {
      final separator = field.indexOf('=');
      if (separator < 1) {
        throw ArgumentError('Invalid rewards page fragment.');
      }
      final name = Uri.decodeComponent(field.substring(0, separator));
      final value = Uri.decodeComponent(field.substring(separator + 1));
      if (params.containsKey(name) || name.length > 32 || value.length > 1024) {
        throw ArgumentError('Invalid rewards page fragment.');
      }
      params[name] = value;
    }
    if (!_amount.hasMatch(params['amount'] ?? '') ||
        !_actionName.hasMatch(_privilege(params))) {
      throw ArgumentError('Invalid rewards page configuration.');
    }
    return Map.unmodifiable(params);
  }

  static String _privilege(Map<String, String> params) {
    final privilege = params['privilege'];
    return privilege == null || privilege.isEmpty ? 'new_user' : privilege;
  }

  static String _newNonce() {
    final random = Random.secure();
    return base64UrlEncode(List.generate(24, (_) => random.nextInt(256)));
  }

  static String _javascriptString(String value) => jsonEncode(
    value,
  ).replaceAll('\u2028', r'\u2028').replaceAll('\u2029', r'\u2029');
}
