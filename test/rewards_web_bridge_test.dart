import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:storyframe/rewards_web_bridge.dart';

const _pageUrl =
    'https://api.dramahill.com/html/hw/withdraw/id/withdraw_reward_dialog.html';
const _rewardsSubmitPath = 'overseas/users/money/withdraw-v8/public';
const _payment = {
  'type': 'diamond',
  'name': 'Example Person',
  'account': '08000000000',
  'document_id': '08000000000',
  'account_type': 'OVO',
  'method': 'OVO',
  'amount': '200',
  'privilege': 'new_user',
};

String _message(RewardsWebBridge bridge, Map<String, Object?> fields) {
  final nonce = RegExp(
    r'const nonce = "([a-zA-Z0-9_-]+)"',
  ).firstMatch(bridge.bootstrap)!.group(1)!;
  return jsonEncode({'nonce': nonce, ...fields});
}

String _post(
  RewardsWebBridge bridge,
  String id, {
  Map<String, Object?> payment = _payment,
  String url = _rewardsSubmitPath,
}) => _message(bridge, {
  'method': 'POST',
  'callbackId': id,
  'url': url,
  'body': payment,
});

List<dynamic> _result(String script) {
  const prefix = 'window.__shortFlickRewardsResult(';
  expect(script, startsWith(prefix));
  expect(script, endsWith(');'));
  return jsonDecode('[${script.substring(prefix.length, script.length - 2)}]')
      as List;
}

void main() {
  test('only the captured HTTPS page, origin and fragment are trusted', () {
    final bridge = RewardsWebBridge(
      page: Uri.parse('$_pageUrl#amount=200'),
      submit: (_) async => throw StateError('Unexpected submit'),
      onAction: (_) {},
      onClose: () {},
    );

    expect(bridge.allowsPage('$_pageUrl#amount=200'), isTrue);
    expect(bridge.allowsPage('$_pageUrl#amount=201'), isFalse);
    expect(bridge.allowsPage('$_pageUrl#amount=200&privilege=other'), isFalse);
    expect(bridge.allowsPage('$_pageUrl?extra=1#amount=200'), isFalse);
    expect(
      bridge.allowsPage('${_pageUrl.replaceFirst('https', 'http')}#amount=200'),
      isFalse,
    );
    expect(
      bridge.allowsPage(
        '${_pageUrl.replaceFirst('api.dramahill.com', 'user@api.dramahill.com')}#amount=200',
      ),
      isFalse,
    );
    expect(
      bridge.allowsPage(
        '${_pageUrl.replaceFirst('api.dramahill.com', 'api.dramahill.com.evil.test')}#amount=200',
      ),
      isFalse,
    );
  });

  test(
    'rejects a different frame token, path and amount before submission',
    () async {
      final responses = <List<dynamic>>[];
      final payments = <Map<String, Object?>>[];
      final bridge = RewardsWebBridge(
        page: Uri.parse('$_pageUrl#amount=200'),
        submit: (payment) async {
          payments.add(payment);
          return {'error': 0};
        },
        onAction: (_) {},
        onClose: () {},
      );
      Future<void> receive(String message) => bridge.receive(
        message,
        evaluate: (script) async => responses.add(_result(script)),
      );

      await receive(
        _message(bridge, {
          'nonce': 'different-token',
          'method': 'POST',
          'callbackId': 'cb_1',
          'url': _rewardsSubmitPath,
          'body': _payment,
        }),
      );
      expect(responses, isEmpty);

      await receive(_post(bridge, 'cb_2', url: '/reports/v3/public'));
      await receive(
        _post(bridge, 'cb_3', payment: {..._payment, 'amount': '201'}),
      );
      await receive(
        _post(bridge, 'cb_4', payment: {..._payment, 'privilege': 'override'}),
      );
      await receive(
        _post(bridge, 'cb_5', payment: {..._payment, 'method': 'DANA'}),
      );
      expect(payments, isEmpty);
      expect(responses.map((entry) => entry[2]), everyElement(isFalse));

      await receive(_post(bridge, 'cb_6'));
      expect(payments, [_payment]);
      expect(responses.last.sublist(1), ['cb_6', true, '{"error":0}']);
    },
  );

  test(
    'submits once and returns response JSON as a safely encoded string',
    () async {
      final submitted = Completer<Map<String, dynamic>>();
      final responses = <List<dynamic>>[];
      var calls = 0;
      final bridge = RewardsWebBridge(
        page: Uri.parse('$_pageUrl#amount=200'),
        submit: (_) {
          calls++;
          return submitted.future;
        },
        onAction: (_) {},
        onClose: () {},
      );
      Future<void> receive(String id) => bridge.receive(
        _post(bridge, id),
        evaluate: (script) async {
          expect(script, isNot(contains('\u2028')));
          responses.add(_result(script));
        },
      );

      final first = receive('cb_1');
      await receive('cb_2');
      expect(calls, 1);
      expect(responses.single.sublist(1), ['cb_2', false, '']);

      final result = {
        'data': {'error': 2, 'message': "Quoted ' value\n\u2028 </script>"},
      };
      submitted.complete(result);
      await first;
      expect(responses.last.sublist(1, 3), ['cb_1', true]);
      expect(jsonDecode(responses.last[3] as String), result);
    },
  );

  test(
    'matching action precedes close and a closed modal drops late replies',
    () async {
      final submitted = Completer<Map<String, dynamic>>();
      final events = <String>[];
      final bridge = RewardsWebBridge(
        page: Uri.parse('$_pageUrl#amount=200&action=refresh&param0=a%20b'),
        submit: (_) => submitted.future,
        onAction: (action) {
          events.add(action.action);
          expect(action.param0, 'a b');
          expect(action.param1, '');
        },
        onClose: () => events.add('closed'),
      );
      Future<void> receive(String message) =>
          bridge.receive(message, evaluate: (_) async => events.add('reply'));

      final pending = receive(_post(bridge, 'cb_1'));
      await receive(
        _message(bridge, {
          'method': 'doAction',
          'action': 'different',
          'param0': 'a b',
          'param1': '',
        }),
      );
      expect(events, isEmpty);
      final action = _message(bridge, {
        'method': 'doAction',
        'action': 'refresh',
        'param0': 'a b',
        'param1': '',
      });
      final actionDispatched = receive(action);
      final secondAction = receive(action);
      final closed = receive(_message(bridge, {'method': 'close'}));
      expect(events, ['refresh', 'closed']);
      await Future.wait([actionDispatched, secondAction, closed]);
      submitted.complete({'error': 0});
      await pending;
      expect(events, ['refresh', 'closed']);
    },
  );

  test(
    'a transport failure rejects the Promise once without leaking details',
    () async {
      final responses = <List<dynamic>>[];
      var calls = 0;
      final bridge = RewardsWebBridge(
        page: Uri.parse('$_pageUrl#amount=200'),
        submit: (_) async {
          calls++;
          throw StateError('Private transport details');
        },
        onAction: (_) {},
        onClose: () {},
      );
      for (final id in ['cb_1', 'cb_2']) {
        await bridge.receive(
          _post(bridge, id),
          evaluate: (script) async {
            expect(script, isNot(contains('Private transport details')));
            responses.add(_result(script));
          },
        );
      }
      expect(calls, 1);
      expect(responses.map((result) => result[2]), everyElement(isFalse));
    },
  );
}
