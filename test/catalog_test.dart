import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/app_language.dart';
import 'package:storyframe/catalog.dart';
import 'package:storyframe/ndp.dart';
import 'package:storyframe/story.dart';

void main() {
  late SharedPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  test(
    'home keeps featured cards separate and paginates by raw list rows',
    () async {
      final transport = _StubNdpClient(preferences, {
        'cardItems': [
          {
            'id': 'featured-1',
            'originDramaId': 9001,
            'title': ' Featured Story ',
            'classifyId': 108,
            'totalOfEpisodes': '36',
            'introduce': ' A family secret. ',
            'coverImgUrl': 'http://covers.example.test/featured.jpg',
          },
          {'id': 'card-only', 'title': 'Card Only', 'totalOfEpisodes': 8},
          {'id': 'featured-1', 'title': 'Duplicate card', 'totalOfEpisodes': 2},
        ],
        'all': [
          {'id': 'featured-1', 'title': 'Catalog title', 'totalOfEpisodes': 28},
          {
            'id': 9002,
            'title': 'Another Story',
            'classifyId': 'Mystery',
            'totalOfEpisodes': 15,
            'coverImgUrl': 'file:///not-a-cover.jpg',
          },
          {
            'id': 'featured-1',
            'title': 'Duplicate story',
            'totalOfEpisodes': 3,
          },
          ...List.filled(17, null),
        ],
        'type_hw': [
          {'id': '108', 'name': 'Period drama'},
        ],
      });

      final page = await CatalogClient(transport).home();

      expect(transport.path, '/overseas/dramas/listhwapp/public');
      expect(transport.query, {'offset': '0', 'limit': '20', 'type': '10'});
      expect(
        page.cardItems.map((story) => story.id),
        unorderedEquals(['featured-1', 'card-only']),
      );
      expect(
        page.stories.map((story) => story.id),
        unorderedEquals(['featured-1', '9002']),
      );
      expect(page.nextOffset, 20);
      expect(page.hasMore, isTrue);

      final featured = page.cardItems.singleWhere(
        (story) => story.id == 'featured-1',
      );
      expect(featured.title, 'Featured Story');
      expect(featured.episodes, 36);
      expect(featured.genre, 'Period drama');
      expect(featured.originId, '9001');
      expect(featured.description, 'A family secret.');
      expect(featured.image, 'https://covers.example.test/featured.jpg');
      final catalogStory = page.stories.singleWhere(
        (story) => story.id == 'featured-1',
      );
      expect(catalogStory.title, 'Catalog title');
      expect(catalogStory.episodes, 28);
      final mystery = page.stories.singleWhere((story) => story.id == '9002');
      expect(mystery.genre, 'Mystery');
      expect(mystery.image, isEmpty);
    },
  );

  test('each home and feed batch shuffles its own unmodifiable list', () async {
    List<Map<String, Object>> rows(String prefix) => [
      for (final index in [1, 2])
        {
          'id': '$prefix-$index',
          'title': '$prefix $index',
          'totalOfEpisodes': 10,
        },
    ];

    final catalog = CatalogClient(
      _StubNdpClient(preferences, {
        'all': rows('story'),
        'cardItems': rows('card'),
        'items': rows('feed'),
      }),
      random: _ShuffleChoices([0, 1, 1, 0, 0, 1]),
    );

    final first = await catalog.home();
    final refreshed = await catalog.home();
    final feed = await catalog.feed();
    final nextFeed = await catalog.feed(offset: feed.nextOffset);

    expect(first.stories.map((story) => story.id), ['story-2', 'story-1']);
    expect(first.cardItems.map((story) => story.id), ['card-1', 'card-2']);
    expect(refreshed.stories.map((story) => story.id), ['story-1', 'story-2']);
    expect(refreshed.cardItems.map((story) => story.id), ['card-2', 'card-1']);
    expect(feed.stories.map((story) => story.id), ['feed-2', 'feed-1']);
    expect(nextFeed.stories.map((story) => story.id), ['feed-1', 'feed-2']);
    expect(() => first.stories.clear(), throwsUnsupportedError);
    expect(() => first.cardItems.clear(), throwsUnsupportedError);
    expect(() => feed.stories.clear(), throwsUnsupportedError);
  });

  test('later home pages ignore featured rows', () async {
    final transport = _StubNdpClient(preferences, {
      'cardItems': [
        {'id': 'featured', 'title': 'Featured Story', 'totalOfEpisodes': 17},
      ],
      'all': [
        {'id': 'latest', 'title': 'Later Story', 'totalOfEpisodes': 36},
      ],
    });

    final page = await CatalogClient(transport).home(offset: 20, type: '104');

    expect(transport.query, {'offset': '20', 'limit': '20', 'type': '104'});
    expect(page.cardItems, isEmpty);
    expect(page.stories.single.id, 'latest');
    expect(page.nextOffset, 21);
    expect(page.hasMore, isFalse);
  });

  test(
    'empty Turkish home falls back by type until a fresh first page',
    () async {
      const homePath = '/overseas/dramas/listhwapp/public';
      const feedPath = '/overseas/dramas/feed/public';
      const turkish = AppLanguage.turkish;
      const english = AppLanguage.english;
      var turkishCatalogAvailable = false;
      final requests = <(String, String?, String, AppLanguage)>[];

      Map<String, Object> row(String id) => {
        'id': id,
        'title': id,
        'totalOfEpisodes': 10,
      };

      final transport = _StubNdpClient(
        preferences,
        {},
        selectedLanguage: () => turkish,
        respond: (path, query, language) {
          final type = query['type'];
          final offset = query['offset']!;
          requests.add((path, type, offset, language));
          if (path == feedPath) {
            return {
              'items': [row('tr-feed')],
            };
          }
          if (type == '104') {
            return {
              'cardItems': [row('tr-card')],
            };
          }
          if (language == turkish && !turkishCatalogAvailable) {
            return {
              'all': [null],
              'cardItems': [
                {'id': 'unusable-card'},
              ],
            };
          }
          return {
            'all': offset == '0'
                ? List.generate(20, (index) => row('${language.code}-$index'))
                : [row('${language.code}-next')],
          };
        },
      );
      final catalog = CatalogClient(transport);

      final first = await catalog.home();
      expect(
        first.stories.map((story) => story.id),
        unorderedEquals(List.generate(20, (index) => 'en-$index')),
      );
      expect(first.nextOffset, 20);
      expect(first.hasMore, isTrue);

      final cardsOnly = await catalog.home(type: '104');
      expect(cardsOnly.stories, isEmpty);
      expect(cardsOnly.cardItems.single.id, 'tr-card');

      final next = await catalog.home(offset: first.nextOffset);
      expect(next.stories.single.id, 'en-next');
      expect((await catalog.feed()).stories.single.id, 'tr-feed');

      turkishCatalogAvailable = true;
      final refreshed = await catalog.home();
      expect(
        refreshed.stories.map((story) => story.id),
        unorderedEquals(List.generate(20, (index) => 'tr-$index')),
      );
      final nextRefreshed = await catalog.home(offset: refreshed.nextOffset);
      expect(nextRefreshed.stories.single.id, 'tr-next');

      expect(requests, [
        (homePath, '10', '0', turkish),
        (homePath, '10', '0', english),
        (homePath, '104', '0', turkish),
        (homePath, '10', '20', english),
        (feedPath, null, '0', turkish),
        (homePath, '10', '0', turkish),
        (homePath, '10', '20', turkish),
      ]);
    },
  );

  test(
    'Watch parses items and rejects rows without a usable series ID or count',
    () async {
      final transport = _StubNdpClient(preferences, {
        'all': [
          {'id': 'home', 'title': 'Home Story', 'totalOfEpisodes': 20},
        ],
        'cardItems': [
          {'id': 'card', 'title': 'Card Story', 'totalOfEpisodes': 12},
        ],
        'items': [
          {'originDramaId': 435, 'title': 'Feed Story', 'totalOfEpisodes': 20},
          {'originDramaId': 0, 'title': 'Missing ID', 'totalOfEpisodes': 5},
          {
            'id': 'bad-count',
            'title': 'Bad Count',
            'totalOfEpisodes': 'unknown',
          },
          {'id': 'blank-title', 'title': '  ', 'totalOfEpisodes': 5},
        ],
      });

      final page = await CatalogClient(transport).feed();

      expect(transport.path, '/overseas/dramas/feed/public');
      expect(transport.query, {'offset': '0', 'limit': '10'});
      expect(page.cardItems, isEmpty);
      final story = page.stories.single;
      expect(story.id, '435');
      expect(story.title, 'Feed Story');
      expect(story.genre, 'Other');
      expect(story.image, isEmpty);
      expect(page.nextOffset, 4);
      expect(page.hasMore, isFalse);
    },
  );

  test(
    'an empty catalog is valid but a non-list collection is rejected',
    () async {
      final empty = _StubNdpClient(preferences, {'all': null});
      final invalid = _StubNdpClient(preferences, {'items': 'unavailable'});

      final page = await CatalogClient(empty).home();

      expect(page.stories, isEmpty);
      expect(page.cardItems, isEmpty);
      expect(page.nextOffset, 0);
      expect(page.hasMore, isFalse);
      await expectLater(
        CatalogClient(invalid).feed(),
        throwsA(isA<FormatException>()),
      );
    },
  );

  const series = Story('tkmp-24', 'A Story', 'Drama', 20, '', originId: '24');

  test('episode detail resolves the exact selected video over HTTPS', () async {
    final transport = _StubNdpClient(preferences, {
      'items': [
        {
          'id': 'tkmp-24',
          'pos': '3',
          'originalVideoUrl':
              'http://media.example.test/3.mp4?signature=signed-value',
        },
      ],
    });

    final url = await CatalogClient(transport).episodeUrl(series, 3);

    expect(transport.path, '/overseas/timer/rl_dramas_feed/public');
    expect(transport.query, {
      'dramaId': 'tkmp-24',
      'offset': '2',
      'limit': '1',
    });
    expect(
      url,
      Uri.parse('https://media.example.test/3.mp4?signature=signed-value'),
    );
  });

  test(
    'plays raw and URL-encoded links while preserving the signature',
    () async {
      const raw =
          'https://media.example.test/第 2 集.m3u8?signature=a%2Fb%2Bc%3D&value=x%26y';
      const encodedPath =
          'https://media.example.test/%E7%AC%AC%202%20%E9%9B%86.m3u8'
          '?signature=a%2Fb%2Bc%3D&value=x%26y';
      for (final address in [
        raw,
        encodedPath,
        Uri.encodeComponent(raw),
        Uri.encodeQueryComponent(raw),
        Uri.encodeComponent(encodedPath),
        Uri.encodeQueryComponent(
          raw.replaceFirst('https:', 'http:'),
        ).replaceFirst('%2F%2F', '//'),
      ]) {
        final transport = _StubNdpClient(preferences, {
          'items': [
            {'id': series.id, 'pos': 2, 'originalVideoUrl': address},
          ],
        });

        final video = await CatalogClient(transport).episodeUrl(series, 2);

        expect(video.toString(), encodedPath, reason: address);
        expect(video.queryParameters, {'signature': 'a/b+c=', 'value': 'x&y'});
      }
    },
  );

  test('rejects invalid and credentialed URLs after decoding', () async {
    for (final address in [
      'https%3A%2F%2Fmedia.example.test%2Fbad%GG',
      Uri.encodeComponent('https://user:password@media.example.test/2.mp4'),
      Uri.encodeComponent('ftp://media.example.test/2.mp4'),
    ]) {
      final transport = _StubNdpClient(preferences, {
        'items': [
          {'id': series.id, 'pos': 2, 'originalVideoUrl': address},
        ],
      });
      await expectLater(
        CatalogClient(transport).episodeUrl(series, 2),
        throwsFormatException,
      );
    }
  });

  test(
    'episode detail retries a missing canonical ID using the origin ID',
    () async {
      for (final useNotFound in [true, false]) {
        final attemptedIds = <String>[];
        final transport = _StubNdpClient(
          preferences,
          {},
          respond: (_, query, _) {
            final id = query['dramaId']!;
            attemptedIds.add(id);
            if (id == series.id) {
              if (useNotFound) throw const NdpHttpException(404);
              return {'items': []};
            }
            return {
              'items': [
                {
                  'id': id,
                  'pos': 1,
                  'originalVideoUrl': 'https://media.example.test/1.mp4',
                },
              ],
            };
          },
        );

        final url = await CatalogClient(transport).episodeUrl(series, 1);

        expect(attemptedIds, ['tkmp-24', '24']);
        expect(url.path, '/1.mp4');
      }
    },
  );

  test('episode detail respects the provider’s zero-based positions', () async {
    const legacy = Story('rl-csj-12', 'A Story', 'Drama', 10, '');
    final transport = _StubNdpClient(preferences, {
      'items': [
        {
          'id': 'csj-12',
          'pos': 1,
          'originalVideoUrl': 'https://media.example.test/2.mp4',
        },
      ],
    });

    final url = await CatalogClient(transport).episodeUrl(legacy, 2);

    expect(transport.query, {
      'dramaId': 'rl-csj-12',
      'offset': '1',
      'limit': '1',
    });
    expect(url.path, '/2.mp4');
  });

  test(
    'episode detail rejects mismatched responses and does not retry server errors',
    () async {
      for (final (id, position) in [('wrong-series', 2), ('tkmp-24', 1)]) {
        final attemptedIds = <String>[];
        final transport = _StubNdpClient(
          preferences,
          {},
          respond: (_, query, _) {
            attemptedIds.add(query['dramaId']!);
            return {
              'items': [
                {
                  'id': id,
                  'pos': position,
                  'originalVideoUrl': 'https://media.example.test/wrong.mp4',
                },
              ],
            };
          },
        );
        await expectLater(
          CatalogClient(transport).episodeUrl(series, 2),
          throwsA(isA<FormatException>()),
        );
        expect(attemptedIds, [series.id]);
      }

      final failed = _StubNdpClient(
        preferences,
        {},
        respond: (_, _, _) => throw const NdpHttpException(500),
      );
      await expectLater(
        CatalogClient(failed).episodeUrl(series, 1),
        throwsA(
          isA<NdpHttpException>().having(
            (error) => error.statusCode,
            'status',
            500,
          ),
        ),
      );
      expect(failed.query['dramaId'], series.id);
    },
  );
}

class _ShuffleChoices extends Fake implements Random {
  _ShuffleChoices(List<int> choices) : _choices = choices.iterator;

  final Iterator<int> _choices;

  @override
  int nextInt(int max) {
    if (max == 1) return 0;
    expect(max, 2);
    if (!_choices.moveNext()) throw StateError('Unexpected shuffle.');
    return _choices.current;
  }
}

class _StubNdpClient extends NdpClient {
  _StubNdpClient(
    super.preferences,
    this.response, {
    super.selectedLanguage,
    this.respond,
  });

  final Map<String, dynamic> response;
  final Map<String, dynamic> Function(
    String path,
    Map<String, String> query,
    AppLanguage language,
  )?
  respond;
  late String path;
  late Map<String, String> query;

  @override
  Future<Map<String, dynamic>> get(
    String path,
    Map<String, String> query, {
    AppLanguage? language,
  }) async {
    this.path = path;
    this.query = query;
    return respond?.call(path, query, language ?? this.language) ?? response;
  }
}
