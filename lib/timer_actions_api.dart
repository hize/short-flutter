import 'dart:convert';

import 'ndp.dart';

enum TimerActionKind { redPacket, webDialog, home, rate, review, copy }

class TimerAction {
  const TimerAction(this.kind, [this.argument = '']);

  final TimerActionKind kind;
  final String argument;

  static TimerAction? parse(Object? name, Object? first, [Object? details]) {
    final kind = switch (timerText(name)?.toLowerCase()) {
      'redpacket' => TimerActionKind.redPacket,
      'webdialog' => TimerActionKind.webDialog,
      'getreward' => TimerActionKind.home,
      'rateia' => TimerActionKind.rate,
      'rateis' || 'rateias' => TimerActionKind.review,
      'setpasteboard' => TimerActionKind.copy,
      _ => null,
    };
    if (kind == null) return null;
    final params = _actionDetails(details);
    final argument =
        timerText(first) ??
        timerText(params['param0']) ??
        timerText(params['url']) ??
        timerText(params['redPacketId'] ?? params['id']) ??
        timerText(details);
    if (argument == null &&
        (kind == TimerActionKind.redPacket ||
            kind == TimerActionKind.webDialog ||
            kind == TimerActionKind.copy)) {
      return null;
    }
    return TimerAction(kind, argument ?? '');
  }

  static Map<Object?, Object?> _actionDetails(Object? value) {
    if (value is Map) return value;
    if (value is String && value.trimLeft().startsWith('{')) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return decoded;
      } on FormatException {
        return const {};
      }
    }
    return const {};
  }
}

class TimerPageInfo {
  const TimerPageInfo({this.autoAction, this.withdrawAction});

  final TimerAction? autoAction;
  final TimerAction? withdrawAction;
}

class RedPacket {
  const RedPacket({
    required this.id,
    required this.style,
    required this.skipDialog,
    this.title,
    this.claim,
    this.cancel,
  });

  final String id;
  final Object style;
  final bool skipDialog;
  final String? title;
  final String? claim;
  final String? cancel;
}

class RewardTask {
  const RewardTask({
    required this.title,
    this.description,
    this.progress,
    this.button,
    this.action,
  });

  final String title;
  final String? description;
  final String? progress;
  final String? button;
  final TimerAction? action;
}

class RewardsTasks {
  const RewardsTasks(this.balance, this.items);

  final String? balance;
  final List<RewardTask> items;
}

class TimerActionsApi {
  TimerActionsApi(this._client);

  final NdpClient _client;

  Future<TimerPageInfo> pageInfo(String scene) async {
    final body = _payload(
      await _client.get('/overseas/timer/info/public', {'scene': scene}),
    );
    return TimerPageInfo(
      autoAction: TimerAction.parse(
        body['autoAction'] ?? body['autoaction'],
        body['autoParam0'] ?? body['param0'],
        body['autoParam'] ?? body['param'],
      ),
      withdrawAction: TimerAction.parse(
        body['wdAction'],
        body['wdParam0'],
        body['wdParam'],
      ),
    );
  }

  Future<RewardsTasks> tasks() async {
    final body = _payload(
      await _client.get('/overseas/tasks/public', const {}),
    );
    final items = body['items'];
    return RewardsTasks(timerText(body['balance'] ?? body['money']), [
      if (items is List)
        for (final item in items.whereType<Map>())
          if (timerText(item['title']) case final title?)
            RewardTask(
              title: title,
              description: timerText(item['desc']),
              progress: timerText(item['time']),
              button: timerText(item['count']),
              action: TimerAction.parse(
                item['action'],
                item['param0'] ?? item['actionParam0'],
                item['param1'] ?? item['param'],
              ),
            ),
    ]);
  }

  Future<RedPacket?> readPacket(String id) async {
    final body = _payload(
      await _client.get('/overseas/red-packet/public', {'id': id}),
    );
    final style = body['style'];
    if (timerText(body['state']) != '0' ||
        (style is! num && (style is! String || style.trim().isEmpty))) {
      return null;
    }
    final skip = body['SkipDialog'] ?? body['skipDialog'];
    return RedPacket(
      id: id,
      style: style!,
      skipDialog:
          skip == true ||
          timerText(skip) == '1' ||
          timerText(skip)?.toLowerCase() == 'true',
      title: timerText(body['title']),
      claim: timerText(body['button']),
      cancel: timerText(body['desc']),
    );
  }

  Future<String?> openPacket(RedPacket packet, Map<String, Object?> ad) async {
    final body = _payload(
      await _client.post('/overseas/red-packet/open', {
        'id': packet.id,
        'adCompleted': jsonEncode(ad),
        'openType': packet.style,
      }),
    );
    return timerText(body['state']) == '0' ? timerText(body['reward']) : null;
  }

  Future<Object?> webRequest(
    String? ratingPage,
    String method,
    String path,
    Object? parameters,
  ) async {
    final route = path.startsWith('/') ? path : '/$path';
    if (ratingPage != null) {
      final event = parameters is List && parameters.length == 1
          ? parameters.single
          : null;
      if (method == 'POST' &&
          route == '/reports/plaintext/public' &&
          event is Map) {
        final context = event['context'];
        final rating = context is Map ? context['start'] : null;
        if (event['page'] == ratingPage &&
            rating is int &&
            rating >= 1 &&
            rating <= 5) {
          return _client.postJson(route, [
            {
              'refer': '',
              'page': ratingPage,
              'action': timerText(event['action']) ?? '',
              'event': '评分',
              'context': {'start': rating},
            },
          ]);
        }
      }
      throw const FormatException('Unsupported rating request.');
    }

    if (method == 'GET') {
      if (route == '/overseas/users/money/info-v3') {
        return _client.getJson(route, const {'scene': 'h5'});
      }
      if (route == '/overseas/users/money/logs-v8/public') {
        return _client.getJson(route, const {});
      }
    }
    if (method == 'POST' && parameters is Map<String, dynamic>) {
      if (route == '/overseas/timer/set-status/public') {
        final status = parameters['status'];
        if (status == 'pause' || status == 'continue') {
          return _client.postJson(route, {'status': status});
        }
      }
      if (route == '/overseas/users/money/withdraw-v8/public' &&
          _validWallet(parameters)) {
        return _client.redeemRewards(parameters);
      }
    }
    throw const FormatException('Unsupported Web dialog request.');
  }

  static final _walletAccount = RegExp(r'^84[0-9]{9}$');
  static final _walletAmount = RegExp(r'^[1-9][0-9]{0,11}$');
  static const _walletKeys = {
    'type',
    'account_type',
    'name',
    'account',
    'amount',
    'privilege',
  };

  static bool _validWallet(Map<String, dynamic> fields) {
    final name = timerText(fields['name']);
    return fields.keys.every(_walletKeys.contains) &&
        fields['type'] == 'ZALOPAY' &&
        fields['account_type'] == 'ZALOPAY' &&
        name != null &&
        name.length >= 3 &&
        name.length <= 100 &&
        _walletAccount.hasMatch(timerText(fields['account']) ?? '') &&
        _walletAmount.hasMatch(timerText(fields['amount']) ?? '') &&
        (timerText(fields['privilege'])?.length ?? 0) <= 128;
  }

  static Map<String, dynamic> _payload(Map<String, dynamic> body) {
    final data = body['data'];
    return {if (data is Map<String, dynamic>) ...data, ...body};
  }
}

String? timerText(Object? value) {
  if (value is num) return value.toString();
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}
