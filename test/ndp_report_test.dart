import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/app_language.dart';
import 'package:storyframe/catalog.dart';
import 'package:storyframe/episode_api.dart';
import 'package:storyframe/ndp.dart';
import 'package:storyframe/startup_configuration.dart';
import 'package:storyframe/story.dart';
import 'package:storyframe/timer_actions_api.dart';

const _uuid = '3D9F7345-ADD7-4690-8C5B-6556ADF159EA';
const _expectedChannel = String.fromEnvironment(
  'SHORTFLICK_API_CHANNEL',
  defaultValue: 'dev',
);
const _events = [
  {
    'event': 'enterFore',
    'action': 'lifecycle',
    'page': 'launch',
    'pageSession': 1795146628,
    'pageTime': 0,
    'clock': 0,
    'localtime': 1795146628,
  },
];
// Independent OpenSSL DES-CBC/PKCS#7 vector for the fixture JSON and body IV.
const _encryptedEvents =
    '/tJnSC+EI5nQ9xPIaNUnsClzXlHautcdcJxQ/xg7fXPvssCjRWD+vefbo3gfy3szrw'
    'JPAvU5dNYzf2sEJ31WajREzo6qhM6fpb4MtEMpZ+cvgMDeKT1/85krbv7fJtVupIv'
    'De3SkTKSlj/nFYRcn5Iu4pCIoFSKzMQB2GjjtJRBucWJj06dtXg';
const _rewardsPayload = {
  'type': 'diamond',
  'method': 'DANA',
  'name': 'Test Wallet',
  'document_id': '0000000000',
  'account': '0000000000',
  'account_type': 'DANA',
  'amount': '200',
  'privilege': 'new_user',
};

void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'ndp_installation_id': _uuid});
    preferences = await SharedPreferences.getInstance();
  });

  test('drama search sends one keyword and keeps the server order', () async {
    const keyword = 'C++ & aşk?';
    final client = _ReportClient(
      _jsonReply([
        {'id': 'second', 'title': 'Second', 'totalOfEpisodes': 12},
        {'id': 'first', 'title': 'First', 'totalOfEpisodes': '8'},
        {'id': 'second', 'title': 'Duplicate', 'totalOfEpisodes': 12},
      ]),
    );
    final catalog = CatalogClient(NdpClient(preferences));
    final stories = await HttpOverrides.runZoned(
      () => catalog.search('  $keyword  '),
      createHttpClient: (_) => client,
    );
    final uri = _decodedRoute(client);
    expect(uri.path, '/overseas/dramas/search/public');
    expect(uri.queryParameters, {'keyword': keyword});
    expect(client.getCount, 1);
    expect(client.postCount, 0);
    expect(
      jsonDecode(client.request.headers.values['x-mygold-trace']!)['channel'],
      _expectedChannel,
    );
    expect(stories.map((story) => story.id), ['second', 'first']);
  });

  test('timer actions use the tasks and red-packet API contracts', () async {
    final clients = [
      for (final reply in <Map<String, Object?>>[
        {
          'autoAction': 'redpacket',
          'autoParam0': 804,
          'wdAction': 'webdialog',
          'wdParam0': '/html/hw/withdraw/vn/withdraw_ewallet.html',
        },
        {
          'balance': '12.50',
          'items': [
            {
              'title': '<b>Daily</b>',
              'time': '1/2',
              'desc': '<i>Watch</i>',
              'count': 'Go',
              'action': 'getreward',
            },
          ],
        },
        {
          'data': {'state': 0, 'style': 3, 'SkipDialog': true},
        },
        {'state': '0', 'reward': '1.25'},
      ])
        _ReportClient(_jsonReply(reply)),
    ];
    var index = 0;
    await HttpOverrides.runZoned(() async {
      final api = TimerActionsApi(NdpClient(preferences));
      final page = await api.pageInfo('task');
      expect(page.autoAction?.argument, '804');
      expect(page.withdrawAction?.kind, TimerActionKind.webDialog);
      final tasks = await api.tasks();
      expect(tasks.balance, '12.50');
      expect(tasks.items.single.action?.kind, TimerActionKind.home);
      final packet = (await api.readPacket('804'))!;
      expect(packet.skipDialog, isTrue);
      expect(await api.openPacket(packet, {'adunit_id': 'test'}), '1.25');
    }, createHttpClient: (_) => clients[index++]);
    final routes = clients.map(_decodedRoute).toList();
    expect(routes.map((route) => route.path), [
      '/overseas/timer/info/public',
      '/overseas/tasks/public',
      '/overseas/red-packet/public',
      '/overseas/red-packet/open',
    ]);
    expect(routes.first.queryParameters, {'scene': 'task'});
    expect(routes[2].queryParameters, {'id': '804'});
    final open = clients.last;
    expect(open.postCount, 1);
    final body = utf8.decode(open.request.body);
    expect(
      jsonDecode(
        ndpEnabled
            ? _decrypt(body, open.request.headers.values['x-vi-session']!)
            : body,
      ),
      {'id': '804', 'openType': 3, 'adCompleted': '{"adunit_id":"test"}'},
    );
  });

  test('the English rating page reports with its own page name', () async {
    const event = {
      'page': 'ios_rate_en',
      'action': '真评分',
      'context': {'start': 4},
    };
    final client = _ReportClient(_jsonReply({'ok': true}));
    final api = TimerActionsApi(NdpClient(preferences));
    await HttpOverrides.runZoned(() async {
      await expectLater(
        api.webRequest('ios_rate_id', 'POST', '/reports/plaintext/public', [
          event,
        ]),
        throwsFormatException,
      );
      await api.webRequest('ios_rate_en', 'POST', '/reports/plaintext/public', [
        event,
      ]);
    }, createHttpClient: (_) => client);
    expect(client.postCount, 1);
    expect(_decodedRoute(client).path, '/reports/plaintext/public');
    final body = utf8.decode(client.request.body);
    expect(
      jsonDecode(
        ndpEnabled
            ? _decrypt(body, client.request.headers.values['x-vi-session']!)
            : body,
      ),
      [
        {...event, 'refer': '', 'event': '评分'},
      ],
    );
  });

  test(
    'episode GETs include the one-based position and playback scene',
    () async {
      const story = Story(
        'rl-example',
        'Example Drama',
        'Drama',
        24,
        'https://example.com/cover.jpg',
        source: 'api',
        scene: 'ttdrama',
      );
      const reply = {
        'showAd': '1',
        'style': '1',
        'rmb': 0.25,
        'button': 'Claim',
        'button2': 'Cancel',
      };
      final clients = List.generate(3, (_) => _ReportClient(_jsonReply(reply)));
      var index = 0;
      await HttpOverrides.runZoned(() async {
        final api = EpisodeApi(NdpClient(preferences));
        final decision = await api.tryUnlock(story, 7);
        expect(decision.showAd, isTrue);
        expect(decision.style, EpisodeUnlockStyle.reward);
        expect(decision.rewardAmount, '0.25');
        expect(decision.claimLabel, 'Claim');
        expect(decision.cancelLabel, 'Cancel');
        await api.reportCompleted(story, 7, fromFeed: true);
        await api.reportCompleted(story, 8, fromFeed: false);
      }, createHttpClient: (_) => clients[index++]);
      const episode = {
        'dramaId': 'rl-example',
        'dramaSrc': 'api',
        'name': 'Example Drama',
        'refer': 'ttdrama',
      };
      final routes = clients.map(_decodedRoute).toList();
      expect(routes.map((uri) => uri.path), [
        '/overseas/timer/try-unlock-drama/public',
        '/overseas/timer/drama-video-completed/public',
        '/overseas/timer/drama-video-completed/public',
      ]);
      expect(routes.first.queryParameters, {
        ...episode,
        'dramaPos': '7',
        'image': story.image,
        'action': '0',
        'scene': 'player',
      });
      expect(routes[1].queryParameters, {
        ...episode,
        'dramaPos': '7',
        'total': '24',
        'scene': 'dramaFeed',
      });
      expect(routes[2].queryParameters, {
        ...episode,
        'dramaPos': '8',
        'total': '24',
        'scene': 'player',
      });
      expect(clients.every((client) => client.getCount == 1), isTrue);
    },
  );

  test('episode unlock POST sends ad information as a JSON string', () async {
    const story = Story('rl-example', 'Example Drama', 'Drama', 24, '');
    const ad = {'adunit_id': 'test-placement', 'rewardState': 0};
    final client = _ReportClient(
      _jsonReply({
        'data': {'unlockCount': '2'},
      }),
    );
    final count = await HttpOverrides.runZoned(
      () => EpisodeApi(NdpClient(preferences)).unlock(story, 7, ad),
      createHttpClient: (_) => client,
    );
    final headers = client.request.headers.values;
    final body = utf8.decode(client.request.body);
    expect(count, 2);
    expect(client.postCount, 1);
    expect(_decodedRoute(client).path, '/overseas/timer/unlock-drama');
    expect(
      ndpEnabled
          ? jsonDecode(_decrypt(body, headers['x-vi-session']!))
          : Uri.splitQueryString(body),
      {
        'action': '0',
        'dramaId': 'rl-example',
        'dramaPos': '7',
        'dramaSrc': '',
        'image': '',
        'name': 'Example Drama',
        'refer': '',
        'ad': jsonEncode(ad),
      },
    );
  });

  test('startup loads ad placements and tabs with one NDP GET', () async {
    const config = {
      'mRewardAd': ' reward-placement ',
      'intstAsReward': ' ',
      'tabsV2': [
        {'type': 'my'},
        {'type': 'dramaFeedV4', 'isDefault': true, 'bottomTabColor': '#1F1F1F'},
        {'type': 'recommend'},
        {'type': 'home', 'enabled': false},
        {'type': 'task'},
      ],
      'tabs': [
        {'type': 'home'},
      ],
    };
    final request = _ReportRequest((headers) {
      final json = jsonEncode(config);
      return _ReportResponse(
        200,
        ndpEnabled
            ? base64.encode(
                _crypt(
                  utf8.encode(json),
                  headers['x-vi-session']!,
                  encrypt: true,
                ),
              )
            : json,
      );
    });
    final client = _ReportClient(request);
    final startup = await HttpOverrides.runZoned(
      () => StartupConfiguration.load(NdpClient(preferences)),
      createHttpClient: (_) => client,
    );

    final headers = request.headers.values;
    expect(client.getCount, 1);
    expect(client.postCount, 0);
    expect(client.uri.host, 'api.shortplaylets.com');
    expect(client.uri.hasQuery, isFalse);
    expect(headers['ndp'], ndpEnabled ? '1' : isNull);
    expect(jsonDecode(headers['x-mygold-trace']!)['channel'], _expectedChannel);
    expect(
      ndpEnabled
          ? _decrypt(client.uri.pathSegments.single, headers['x-vi-session']!)
          : client.uri.path,
      '/overseas/configs/public',
    );
    expect(startup.rewardedPlacement, 'reward-placement');
    expect(startup.interstitialPlacement, isNull);
    expect(startup.tabs, [AppTab.profile, AppTab.watch, AppTab.rewards]);
    expect(startup.initialTab, AppTab.watch);
    expect(startup.navigationBackground, isNull);
    expect(client.closed, isTrue);
  });

  test('startup safely defaults when the request fails', () async {
    final client = _ReportClient(
      _ReportRequest((_) => _ReportResponse(503, '')),
    );
    final configuration = await HttpOverrides.runZoned(
      () => StartupConfiguration.load(NdpClient(preferences)),
      createHttpClient: (_) => client,
    );

    expect(configuration, same(StartupConfiguration.defaults));
    expect(client.getCount, 1);
    expect(client.closed, isTrue);
  });

  test(
    'report wraps the route and sends separately encrypted gzip bytes',
    () async {
      final request = _ReportRequest((headers) {
        final iv = headers['x-vi-session']!;
        final encoded = ndpEnabled
            ? base64
                  .encode(_crypt(utf8.encode('{}'), iv, encrypt: true))
                  .replaceAll('=', '')
            : '{}';
        return _ReportResponse(200, encoded);
      });
      final client = _ReportClient(request);
      await HttpOverrides.runZoned(
        () => NdpClient(
          preferences,
          selectedLanguage: () => AppLanguage.portuguese,
        ).report(_events),
        createHttpClient: (_) => client,
      );

      final uri = client.uri;
      final headers = request.headers.values;
      final iv = headers['x-vi-session']!;
      expect(iv, matches(RegExp(r'^[A-Za-z0-9]{8}$')));
      expect(uri.scheme, 'https');
      expect(uri.host, 'api.shortplaylets.com');
      expect(uri.hasQuery, isFalse);
      expect(headers['ndp'], ndpEnabled ? '1' : isNull);
      if (ndpEnabled) {
        expect(_decrypt(uri.pathSegments.single, iv), '/reports/v3/public');
      } else {
        expect(uri.path, '/reports/v3/public');
        expect(iv, '12345678');
      }
      expect(headers['x-vi-body'], '12345678');
      expect(
        headers['content-type'],
        'application/octet-stream; charset=utf-8',
      );
      expect(request.followRedirects, isFalse);
      expect(request.contentLength, request.body.length);
      expect(client.closed, isTrue);

      final trace =
          jsonDecode(headers['x-mygold-trace']!) as Map<String, dynamic>;
      expect(trace['uuid2'], _uuid);
      expect(trace['pkg'], 'com.shortflick.playlets');
      expect(trace['ver'], '1.0.0.261204');
      expect(trace['channel'], _expectedChannel);
      expect(trace['language'], 'pt');
      expect(trace['sub'], 'br');
      final cookie = headers['cookie']!;
      expect(cookie, startsWith('Session='));
      final session = _decrypt(Uri.decodeComponent(cookie.substring(8)), iv);
      expect(jsonDecode(session), trace);
      expect(utf8.decode(gzip.decode(request.body)), _encryptedEvents);
    },
  );

  test(
    'report accepts an empty success and propagates a server failure',
    () async {
      Future<void> attempt(int status) {
        final client = _ReportClient(
          _ReportRequest((_) => _ReportResponse(status, '')),
        );
        return HttpOverrides.runZoned(
          () => NdpClient(preferences).report(_events),
          createHttpClient: (_) => client,
        );
      }

      await attempt(204);
      await expectLater(
        attempt(503),
        throwsA(
          isA<NdpHttpException>().having(
            (error) => error.statusCode,
            'status',
            503,
          ),
        ),
      );
    },
  );

  test('reward redemption sends JSON with the session IV', () async {
    const serverResponse = {
      'data': {'error': 1, 'message': 'Test rejection'},
    };
    final request = _ReportRequest((headers) {
      final response = jsonEncode(serverResponse);
      final body = ndpEnabled
          ? base64
                .encode(
                  _crypt(
                    utf8.encode(response),
                    headers['x-vi-session']!,
                    encrypt: true,
                  ),
                )
                .replaceAll('=', '')
          : response;
      return _ReportResponse(200, body);
    });
    final client = _ReportClient(request);
    final response = await HttpOverrides.runZoned(
      () => NdpClient(preferences).redeemRewards(_rewardsPayload),
      createHttpClient: (_) => client,
    );

    final headers = request.headers.values;
    final iv = headers['x-vi-session']!;
    final uri = client.uri;
    final body = utf8.decode(request.body);
    expect(response, serverResponse);
    expect(uri.scheme, 'https');
    expect(uri.host, 'api.shortplaylets.com');
    expect(uri.hasQuery, isFalse);
    expect(
      ndpEnabled ? _decrypt(uri.pathSegments.single, iv) : uri.path,
      '/overseas/users/money/withdraw-v8/public',
    );
    expect(jsonDecode(ndpEnabled ? _decrypt(body, iv) : body), _rewardsPayload);
    expect(headers['ndp'], ndpEnabled ? '1' : isNull);
    expect(headers['content-type'], 'application/json; charset=utf-8');
    expect(headers['x-vi-body'], isNull);
    final session = Uri.decodeComponent(headers['cookie']!.substring(8));
    expect(_decrypt(session, iv), headers['x-mygold-trace']);
    expect(jsonDecode(headers['x-mygold-trace']!)['uuid2'], _uuid);
    expect(request.followRedirects, isFalse);
    expect(request.contentLength, request.body.length);
    expect(client.closed, isTrue);
  });

  test(
    'reward redemption surfaces an HTTP redirect without retrying',
    () async {
      final request = _ReportRequest((_) => _ReportResponse(307, ''));
      final client = _ReportClient(request);
      final call = HttpOverrides.runZoned(
        () => NdpClient(preferences).redeemRewards(_rewardsPayload),
        createHttpClient: (_) => client,
      );

      await expectLater(
        call,
        throwsA(
          isA<NdpHttpException>().having(
            (error) => error.statusCode,
            'status',
            307,
          ),
        ),
      );
      expect(request.followRedirects, isFalse);
      expect(client.postCount, 1);
      expect(client.closed, isTrue);
    },
  );
}

String _decrypt(String text, String iv) => utf8.decode(
  _crypt(base64.decode(base64.normalize(text)), iv, encrypt: false),
);

_ReportRequest _jsonReply(Object reply) => _ReportRequest((headers) {
  final json = jsonEncode(reply);
  return _ReportResponse(
    200,
    ndpEnabled
        ? base64.encode(
            _crypt(utf8.encode(json), headers['x-vi-session']!, encrypt: true),
          )
        : json,
  );
});

Uri _decodedRoute(_ReportClient client) => ndpEnabled
    ? Uri.parse(
        _decrypt(
          client.uri.pathSegments.single,
          client.request.headers.values['x-vi-session']!,
        ),
      )
    : client.uri;

Uint8List _crypt(List<int> bytes, String iv, {required bool encrypt}) {
  final desKey = utf8.encode(_uuid.split('').reversed.take(8).join());
  final padded =
      PaddedBlockCipherImpl(
        PKCS7Padding(),
        CBCBlockCipher(DESedeEngine()),
      )..init(
        encrypt,
        PaddedBlockCipherParameters(
          ParametersWithIV(
            KeyParameter(Uint8List.fromList([...desKey, ...desKey, ...desKey])),
            utf8.encode(iv),
          ),
          null,
        ),
      );
  return padded.process(Uint8List.fromList(bytes));
}

class _ReportClient extends Fake implements HttpClient {
  _ReportClient(this.request);

  final _ReportRequest request;
  late Uri uri;
  bool closed = false;
  int getCount = 0;
  int postCount = 0;

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    getCount++;
    uri = url;
    return request;
  }

  @override
  Future<HttpClientRequest> postUrl(Uri url) async {
    postCount++;
    uri = url;
    return request;
  }

  @override
  void close({bool force = false}) => closed = true;
}

class _ReportRequest extends Fake implements HttpClientRequest {
  _ReportRequest(this._respond);

  final _ReportResponse Function(Map<String, String>) _respond;
  final body = <int>[];

  @override
  final _ReportHeaders headers = _ReportHeaders();

  @override
  bool followRedirects = true;

  @override
  int contentLength = -1;

  @override
  void add(List<int> data) => body.addAll(data);

  @override
  Future<HttpClientResponse> close() async => _respond(headers.values);
}

class _ReportHeaders extends Fake implements HttpHeaders {
  final values = <String, String>{};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    values[name.toLowerCase()] = value.toString();
  }
}

class _ReportResponse extends Stream<List<int>> implements HttpClientResponse {
  _ReportResponse(this.statusCode, this._body);

  final String _body;

  @override
  final int statusCode;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(utf8.encode(_body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
