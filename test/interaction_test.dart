import 'package:flutter/foundation.dart';
// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/catalog.dart';
import 'package:storyframe/library.dart';
import 'package:storyframe/main.dart';
import 'package:storyframe/player.dart';
import 'package:storyframe/profile.dart';
import 'package:storyframe/reporting.dart';
import 'package:storyframe/story.dart';

void main() {
  late SharedPreferences preferences;
  late Library library;
  late Future<bool> Function() showAd;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    library = Library(preferences);
    showAd = () async => true;
  });

  tearDown(() => library.dispose());

  CatalogPage page(List<Story> items, {bool hasMore = false, int offset = 0}) =>
      CatalogPage(
        stories: items,
        nextOffset: offset + items.length,
        hasMore: hasMore,
      );

  Storyframe app(
    Library library, {
    Future<CatalogPage> Function(int)? home,
    Future<CatalogPage> Function(int)? feed,
    EpisodeUrlLoader? playback,
    AppReporting? reporting,
  }) => Storyframe(
    library: library,
    loadHome: home ?? (_) async => page(stories),
    loadFeed: feed ?? (_) async => page(stories),
    showRewardedAd: () => showAd(),
    loadPlaybackUrl: playback,
    reporting: reporting,
  );

  Future<void> start(WidgetTester tester, {Storyframe? application}) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(application ?? app(library));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('reports visible tabs, detail, and episode sheets in order', (
    tester,
  ) async {
    final payloads = <Map<String, Object?>>[];
    final reporting = AppReporting(preferences, (events) async {
      payloads.addAll(events);
    });
    await start(tester, application: app(library, reporting: reporting));
    await tap(tester, find.text('Recommend'));
    await tap(tester, find.text('All episodes'));
    await tap(tester, find.text('All episodes'));
    await tap(tester, find.bySemanticsLabel('Episode 7, locked'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.bySemanticsLabel('Back'));
    await reporting.flush();

    final pages = payloads
        .where((event) => event['event'] == 'viewAppear')
        .map((event) => event['page']);
    expect(pages, [
      'home',
      'feed',
      'playback',
      'episode_picker',
      'episode_unlock',
      'episode_picker',
      'playback',
      'feed',
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('keeps search and navigation usable across Duo display sizes', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    Future<void> display(Size size, FakeViewPadding safe) async {
      tester.view.physicalSize = size;
      tester.view.padding = safe;
      tester.view.viewPadding = safe;
      await tester.pumpAndSettle();
    }

    await display(
      const Size(466, 678),
      const FakeViewPadding(right: 102, bottom: 28),
    );
    await tester.pumpWidget(app(library));
    await tester.pumpAndSettle();
    final watch = find.text('Recommend');
    final search = find.text('Search');
    expect(tester.getRect(search).right, lessThanOrEqualTo(364));
    expect(tester.getCenter(watch).dy, greaterThan(560));
    await tap(tester, search);
    await tester.enterText(find.byType(TextField), 'rain');
    await tester.pumpAndSettle();

    await display(
      const Size(669, 951),
      const FakeViewPadding(top: 50, right: 20, bottom: 30),
    );
    expect(find.text('rain'), findsOneWidget);
    expect(find.text('After the Rain'), findsOneWidget);
    expect(tester.getCenter(watch).dy, greaterThan(820));

    await display(
      const Size(951, 669),
      const FakeViewPadding(right: 102, bottom: 25),
    );
    expect(find.text('rain'), findsOneWidget);
    expect(tester.getCenter(watch).dx, greaterThan(760));
    expect(tester.getRect(watch).right, lessThanOrEqualTo(849));
    expect(tester.getRect(find.byType(TextField)).right, lessThan(800));

    await display(
      const Size(951, 669),
      const FakeViewPadding(left: 102, bottom: 25),
    );
    expect(tester.getRect(watch).left, greaterThanOrEqualTo(102));
    expect(tester.getCenter(watch).dx, lessThan(190));
    expect(tester.getRect(find.byType(TextField)).left, greaterThan(180));
    expect(find.text('After the Rain'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('loads the Watch feed independently and pages when advancing', (
    tester,
  ) async {
    final homeOffsets = <int>[];
    final feedOffsets = <int>[];
    await start(
      tester,
      application: app(
        library,
        home: (offset) async {
          homeOffsets.add(offset);
          return page([stories.first]);
        },
        feed: (offset) async {
          feedOffsets.add(offset);
          return page(
            [stories[offset + 1]],
            hasMore: offset == 0,
            offset: offset,
          );
        },
      ),
    );
    expect(homeOffsets, [0]);
    expect(feedOffsets, isEmpty);
    await tap(tester, find.text('Recommend'));
    expect(feedOffsets, [0]);
    expect(find.text(stories[1].title), findsOneWidget);
    await tap(tester, find.text('Next'));
    expect(feedOffsets, [0, 1]);
    expect(find.text(stories[2].title), findsOneWidget);
    expect(library.history, ['demo:2']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('retains the player and episode sheet as the Duo unfolds', (
    tester,
  ) async {
    await start(tester);
    await tester.binding.setSurfaceSize(const Size(466, 678));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Start watching'));
    await tap(tester, find.text('All episodes'));
    await tester.binding.setSurfaceSize(const Size(669, 951));
    await tester.pumpAndSettle();
    expect(find.text('YOUR STORY'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Episode 7, locked'));
    await tester.binding.setSurfaceSize(const Size(951, 669));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Watch ad to unlock'));
    expect(find.text('EPISODE 07'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(466, 678));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('EPISODE 07'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'only requests an eligible detail episode and reloads on unlock',
    (tester) async {
      final requested = <(String, int)>[];
      await start(
        tester,
        application: app(
          library,
          playback: (story, episode) async {
            requested.add((story.id, episode));
            throw const FormatException('No video available in this test.');
          },
        ),
      );
      await tap(tester, find.text('Start watching'));
      expect(requested, [('demo:0', 1)]);
      await tap(tester, find.text('All episodes'));
      await tap(tester, find.bySemanticsLabel('Episode 7, locked'));
      showAd = () async => false;
      await tap(tester, find.text('Watch ad to unlock'));
      expect(requested, [('demo:0', 1)]);
      showAd = () async => true;
      await tap(tester, find.text('Watch ad to unlock'));
      expect(requested, [('demo:0', 1), ('demo:0', 7)]);
      await tester.binding.setSurfaceSize(const Size(669, 951));
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(requested, [('demo:0', 1), ('demo:0', 7)]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Watch loads video and pauses its player behind detail', (
    tester,
  ) async {
    final requested = <(String, int)>[];
    await start(
      tester,
      application: app(
        library,
        playback: (story, episode) async {
          requested.add((story.id, episode));
          throw const FormatException('No video available in this test.');
        },
      ),
    );

    StoryPlayer feedPlayer() => tester
        .widgetList<StoryPlayer>(find.byType(StoryPlayer, skipOffstage: false))
        .singleWhere((player) => player.onBack == null);

    await tap(tester, find.text('Recommend'));
    expect(requested, [('demo:0', 1)]);
    expect(feedPlayer().playbackActive, isTrue);
    await tap(tester, find.text('All episodes'));
    expect(requested, [('demo:0', 1), ('demo:0', 1)]);
    expect(feedPlayer().playbackActive, isFalse);
    await tap(tester, find.bySemanticsLabel('Back'));
    expect(feedPlayer().playbackActive, isTrue);
    expect(requested, hasLength(2));

    await tap(tester, find.text('Next'));
    expect(requested.last, ('demo:1', 1));
    expect(requested, hasLength(3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('filters titles and returns to the original search', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('Mystery'));
    expect(find.text('Mystery stories'), findsOneWidget);
    expect(find.text('The Last Secret'), findsOneWidget);
    expect(find.text('The Other Side of Us'), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, 550));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Search'));
    const query = '  rOmAnCe   RAIN  ';
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('After the Rain'), findsOneWidget);
    expect(find.text('A Second First Kiss'), findsNothing);
    expect(find.text('The Last Secret'), findsNothing);
    await tap(tester, find.text('After the Rain'));
    expect(find.text('NOW PLAYING'), findsOneWidget);
    expect(find.text('Discover'), findsNothing);
    await tap(tester, find.bySemanticsLabel('Back'));
    expect(find.text(query), findsOneWidget);
    expect(find.text('After the Rain'), findsOneWidget);
    await tap(tester, find.byTooltip('Clear search'));
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('The Other Side of Us'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'no such series');
    await tester.pumpAndSettle();
    expect(find.text('No stories found. Try another search.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Watch enters detail before showing the episode sheet', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('Recommend'));
    expect(find.text('Discover'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Play preview'));
    expect(find.text('Playback preview'), findsOneWidget);
    await tap(tester, find.text('All episodes'));
    expect(find.text('Discover'), findsNothing);
    expect(find.bySemanticsLabel('Pause preview'), findsOneWidget);
    expect(find.text('YOUR STORY'), findsNothing);
    await tap(tester, find.text('All episodes'));
    expect(find.text('YOUR STORY'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Episode 6'));
    expect(find.text('EPISODE 06'), findsOneWidget);
    await tap(tester, find.text('All episodes'));
    await tap(tester, find.bySemanticsLabel('Episode 7, locked'));
    expect(find.text('Unlock episode 07'), findsOneWidget);
    showAd = () async => false;
    await tap(tester, find.text('Watch ad to unlock'));
    expect(find.text('Unlock episode 07'), findsOneWidget);
    expect(library.episodeFor(stories[0].id), 6);
    expect(library.unlockedFor(stories[0].id), isEmpty);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    showAd = () async => true;
    expect(find.text('Unlock episode 07'), findsNothing);
    expect(find.text('YOUR STORY'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Episode 7, locked'));
    await tap(tester, find.text('Watch ad to unlock'));
    expect(find.text('YOUR STORY'), findsNothing);
    expect(find.text('EPISODE 07'), findsOneWidget);
    expect(find.text('Episode unlocked'), findsOneWidget);
    await tap(tester, find.text('My list'));
    expect(find.text('Added to My list'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Back'));
    expect(find.text('Recommend'), findsOneWidget);
    expect(find.text('EPISODE 07'), findsOneWidget);
    await tester.dragFrom(const Offset(180, 400), const Offset(0, -155));
    await tester.pumpAndSettle();
    expect(find.text('The Other Side of Us'), findsOneWidget);
    expect(find.text('EPISODE 01'), findsOneWidget);
    await preferences.reload();
    final restored = Library(preferences);
    expect(restored.history, ['demo:1', 'demo:0']);
    expect(restored.saved, {'demo:0'});
    expect(restored.unlockedFor('demo:0'), {7});
    expect(restored.episodeFor('demo:0'), 7);
    restored.dispose();
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reopens persisted history and My list after a restart', (
    tester,
  ) async {
    final source = stories[2];
    final onlineStory = Story(
      'remote-rain',
      source.title,
      source.genre,
      source.episodes,
      source.image,
    );
    await start(
      tester,
      application: app(library, home: (_) async => page([onlineStory])),
    );
    expect(find.text('Continue watching'), findsNothing);
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Watch history'));
    expect(find.textContaining('Your watch history is empty.'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    await tap(tester, find.text('My list'));
    expect(find.textContaining('Your list is empty.'), findsOneWidget);
    await tap(tester, find.text('Discover'));
    await tap(tester, find.text('Search'));
    await tap(tester, find.text('After the Rain'));
    await tap(tester, find.text('All episodes'));
    await tap(tester, find.bySemanticsLabel('Episode 5'));
    await tap(tester, find.text('My list'));
    await tap(tester, find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
    await preferences.reload();
    final restored = Library(preferences);
    addTearDown(restored.dispose);
    await tester.pumpWidget(app(restored, home: (_) async => page([])));
    await tester.pumpAndSettle();

    await tap(tester, find.text('VIEW ALL'));
    expect(find.text('Watch history'), findsOneWidget);
    expect(find.text('Resume episode 5'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Make it yours.'), findsOneWidget);
    await tap(tester, find.text('My list'));
    expect(find.text('After the Rain'), findsOneWidget);
    await tap(tester, find.text('Discover'));
    await tap(tester, find.text('Resume episode 5'));
    expect(find.text('After the Rain'), findsOneWidget);
    expect(find.text('EPISODE 05'), findsOneWidget);
    await tap(tester, find.text('My list'));
    expect(find.text('Removed from My list'), findsOneWidget);
    await preferences.reload();
    final reopened = Library(preferences);
    expect(reopened.saved, isEmpty);
    expect(reopened.history, ['remote-rain']);
    reopened.dispose();
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('search follows dark appearance and Plus follows its flag', (
    tester,
  ) async {
    await start(tester);
    await tap(tester, find.text('Profile'));
    if (plusEnabled) {
      await tap(tester, find.text('Explore Plus'));
      await tap(tester, find.text('Monthly'));
      await tap(tester, find.text('Continue · Monthly'));
      expect(
        find.text('Subscription preview · no purchase made'),
        findsOneWidget,
      );
      await tap(tester, find.byTooltip('Back'));
      await tester.pumpAndSettle(const Duration(seconds: 3));
    } else {
      expect(find.text('Explore Plus'), findsNothing);
      expect(find.text('SHORTFLICK PLUS'), findsNothing);
    }
    await tap(tester, find.text('Dark appearance'));
    expect(find.text('On'), findsOneWidget);
    await preferences.reload();
    final restored = Library(preferences);
    expect(restored.dark, isTrue);
    restored.dispose();

    await tap(tester, find.text('Discover'));
    await tap(tester, find.text('Search'));
    final field = find.byType(TextField);
    final fieldContext = tester.element(field);
    expect(Theme.of(fieldContext).brightness, Brightness.dark);
    expect(
      Theme.of(fieldContext).inputDecorationTheme.fillColor,
      const Color(0xff223246),
    );
    await tester.enterText(field, 'comedy');
    await tester.pumpAndSettle();
    expect(find.text('A Little Unexpected'), findsOneWidget);
    expect(find.text('After the Rain'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  test('preserves the last formerly free episode in older stored data', () async {
    await preferences.setString(
      'storyframe.library.v1',
      '{"current":0,"saved":[0],"history":[0],"episodes":{"0":8},"unlocked":{"1":[9]}}',
    );
    final restored = Library(preferences);
    expect(restored.history, ['demo:0']);
    expect(restored.saved, {'demo:0'});
    expect(restored.episodeFor('demo:0'), 8);
    expect(restored.isAvailable('demo:0', 7), isFalse);
    expect(restored.isAvailable('demo:0', 8), isTrue);
    expect(restored.isAvailable('demo:1', 9), isTrue);
    restored.dispose();
  });
}
