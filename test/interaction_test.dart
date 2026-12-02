import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/app_language.dart';
import 'package:storyframe/catalog.dart';
import 'package:storyframe/l10n/app_localizations.dart';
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

  CatalogPage page(
    List<Story> items, {
    List<Story> cardItems = const [],
    bool hasMore = false,
    int offset = 0,
  }) => CatalogPage(
    stories: items,
    cardItems: cardItems,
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
    loadHome: home ?? (_) async => page(stories, cardItems: [stories.first]),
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

  testWidgets('defaults to English and keeps the chosen app language', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [Locale('es', 'MX')];
    addTearDown(dispatcher.clearLocalesTestValue);
    final homeLanguages = <AppLanguage>[];
    final feedLanguages = <AppLanguage>[];
    await start(
      tester,
      application: app(
        library,
        home: (_) async {
          homeLanguages.add(library.language);
          return page(stories);
        },
        feed: (_) async {
          feedLanguages.add(library.language);
          return page(stories);
        },
      ),
    );
    expect(find.text('Search'), findsOneWidget);
    await tap(tester, find.text('Recommend'));
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Dark appearance'));
    await tap(tester, find.text('Language'));
    await tap(tester, find.text('Español'));
    expect(find.text('Idioma'), findsOneWidget);
    await tap(tester, find.text('Descubrir'));
    await tap(tester, find.text('Buscar'));
    expect(find.text('Descubre historias'), findsOneWidget);
    await tap(tester, find.text('Para ti'));
    await tap(tester, find.text('Todos los episodios'));
    await tap(tester, find.text('Todos los episodios'));
    await tap(tester, find.bySemanticsLabel('Episodio 7, bloqueado'));
    final unlock = find.text('Ver anuncio para desbloquear');
    expect(unlock, findsOneWidget);
    expect(Theme.of(tester.element(unlock)).brightness, Brightness.dark);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.bySemanticsLabel('Volver'));

    await tap(tester, find.text('Perfil'));
    await tap(tester, find.text('Idioma'));
    await tap(tester, find.text('Português (Brasil)'));
    expect(find.text('Descobrir'), findsOneWidget);
    await tap(tester, find.text('Para você'));
    expect(find.text('Todos os episódios'), findsOneWidget);
    expect(homeLanguages, AppLanguage.values);
    expect(feedLanguages, AppLanguage.values);

    await tester.pumpWidget(const SizedBox());
    await preferences.reload();
    final restored = Library(preferences);
    await tester.pumpWidget(app(restored));
    await tester.pumpAndSettle();
    expect(find.text('Descobrir'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('Buscar'))).brightness,
      Brightness.dark,
    );
    await tester.pumpWidget(const SizedBox());
    restored.dispose();
  });

  testWidgets('Profile values and chevrons stay right aligned across locales', (
    tester,
  ) async {
    final dispatcher = tester.platformDispatcher;
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    await start(tester);
    await tap(tester, find.text('Profile'));

    Rect chevronFor(String label) {
      final row = find
          .ancestor(of: find.text(label), matching: find.byType(Row))
          .first;
      return tester.getRect(
        find.descendant(of: row, matching: find.byIcon(Icons.chevron_right)),
      );
    }

    double paintedRightEdge(String value) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(value));
      final boxes = RegExp(r'\S+')
          .allMatches(value)
          .expand(
            (word) => paragraph.getBoxesForSelection(
              TextSelection(baseOffset: word.start, extentOffset: word.end),
            ),
          );
      return boxes
          .map((box) => paragraph.localToGlobal(Offset(box.right, box.top)).dx)
          .reduce(math.max);
    }

    for (final (width, scale) in [(390.0, 1.0), (320.0, 2.0)]) {
      await tester.binding.setSurfaceSize(Size(width, 844));
      dispatcher.textScaleFactorTestValue = scale;
      if (scale > 1) library.toggleTheme();

      for (final language in AppLanguage.values) {
        library.setLanguage(language);
        await tester.pumpAndSettle();
        final strings = AppLocalizations.of(
          tester.element(find.byType(Profile)),
        );
        final reference = chevronFor(strings.profileMyList);
        final valueEdge = paintedRightEdge(language.nativeName);
        final rows = [
          (strings.profileLanguage, language.nativeName),
          (
            strings.profileDarkAppearance,
            library.dark ? strings.profileOn : strings.profileOff,
          ),
          (strings.profileClearCache, strings.profileCacheSize),
        ];

        for (final (label, value) in rows) {
          final layout =
              '$label, ${language.code}, ${width.round()} pt at $scale×';
          expect(
            chevronFor(label).right,
            closeTo(reference.right, 0.1),
            reason: layout,
          );
          expect(
            paintedRightEdge(value),
            closeTo(valueEdge, 1),
            reason: layout,
          );
        }
        expect(valueEdge, lessThan(reference.left));
        expect(tester.takeException(), isNull);
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Discover swipes and plays only cardItems in the carousel', (
    tester,
  ) async {
    const first = Story('card-a', 'First carousel drama', 'Drama', 10, '');
    const second = Story('card-b', 'Second carousel drama', 'Drama', 12, '');
    const regular = Story(
      'regular-a',
      'Regular catalog drama',
      'Drama',
      14,
      '',
    );
    await start(
      tester,
      application: app(
        library,
        home: (_) async => page([regular], cardItems: [first, second]),
      ),
    );
    final carousel = find.byType(PageView);
    expect(carousel, findsOneWidget);
    expect(find.text(first.title).hitTestable(), findsOneWidget);
    expect(find.text(regular.title), findsOneWidget);
    expect(
      find.descendant(of: carousel, matching: find.text(regular.title)),
      findsNothing,
    );

    await tester.drag(carousel, const Offset(-310, 0));
    await tester.pumpAndSettle();
    expect(find.text(second.title).hitTestable(), findsOneWidget);
    await tap(tester, find.text('Start watching').hitTestable());
    expect(library.history.first, second.id);
    expect(find.text(second.title), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scrolling Discover requests the next page and can retry it', (
    tester,
  ) async {
    final initial = [
      for (var index = 0; index < 20; index++)
        Story('first:$index', 'First page $index', 'Drama', 12, ''),
    ];
    const added = Story('next:0', 'New from page two', 'Drama', 12, '');
    final offsets = <int>[];
    final nextPage = Completer<CatalogPage>();
    await start(
      tester,
      application: app(
        library,
        home: (offset) async {
          offsets.add(offset);
          if (offset == 0) return page(initial, hasMore: true);
          if (offsets.length == 2) return nextPage.future;
          return page([added], offset: offset);
        },
      ),
    );
    final list = find.byType(ListView);
    expect(find.text('Start watching'), findsNothing);
    expect(offsets, [0]);
    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(offsets, [0]);

    await tester.drag(list, const Offset(0, -2300));
    await tester.pump();
    expect(offsets, [0, 20]);
    await tester.drag(list, const Offset(0, -300));
    await tester.pump();
    expect(offsets, [0, 20]);

    nextPage.completeError(Exception('offline'));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Try again'));
    expect(offsets, [0, 20, 20]);
    expect(find.text(added.title), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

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

  testWidgets('detail displays the latest selection before its video loads', (
    tester,
  ) async {
    final pending = <int, Completer<Uri>>{};
    await start(
      tester,
      application: app(
        library,
        playback: (_, episode) =>
            pending.putIfAbsent(episode, Completer<Uri>.new).future,
      ),
    );
    await tap(tester, find.text('Start watching'));
    await tap(tester, find.text('All episodes'));
    expect(find.text('Current episode 1'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Episode 2'));
    expect(find.text('EPISODE 02'), findsOneWidget);
    expect(find.text('EPISODE 01'), findsNothing);
    expect(pending.keys, [1, 2]);

    await tap(tester, find.text('All episodes'));
    expect(find.text('Current episode 2'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Episode 5'));
    expect(pending.keys, [1, 2, 5]);
    await tester.binding.setSurfaceSize(const Size(466, 410));
    pending[1]!.completeError(const FormatException('Stale first request.'));
    pending[2]!.completeError(const FormatException('Stale second request.'));
    await tester.pumpAndSettle();
    final current = find.text('EPISODE 05');
    expect(current, findsOneWidget);
    expect(tester.getRect(current).bottom, lessThan(145));
    expect(find.text('Loading episode…'), findsOneWidget);
    expect(find.text('Retry playback'), findsNothing);

    await tap(tester, find.bySemanticsLabel('Episodes').first);
    expect(find.text('Current episode 5'), findsOneWidget);
    final selected = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == 'Episode 5' &&
          widget.properties.selected == true,
    );
    expect(selected, findsOneWidget);
    await tester.binding.handlePopRoute();
    pending[5]!.completeError(const FormatException('No video in this test.'));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(current, findsOneWidget);
    expect(find.text('Retry playback'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a late next-story response keeps a newer detail selection', (
    tester,
  ) async {
    final nextPage = Completer<CatalogPage>();
    final offsets = <int>[];
    await start(
      tester,
      application: app(
        library,
        home: (offset) {
          offsets.add(offset);
          return offset == 0
              ? Future.value(
                  page(
                    [stories.first],
                    cardItems: [stories.first],
                    hasMore: true,
                  ),
                )
              : nextPage.future;
        },
      ),
    );
    await tap(tester, find.text('Start watching'));
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(offsets, [0, 1]);
    await tap(tester, find.text('All episodes'));
    await tap(tester, find.bySemanticsLabel('Episode 2'));
    expect(find.text('EPISODE 02'), findsOneWidget);

    nextPage.complete(page([stories[1]], offset: 1));
    await tester.pumpAndSettle(const Duration(seconds: 3));
    expect(find.text('EPISODE 02'), findsOneWidget);
    expect(find.text(stories[1].title), findsNothing);
    expect(library.episodeFor(stories.first.id), 2);
    await tester.pumpWidget(const SizedBox());
  });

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

  testWidgets('episode picker and ad prompt use the dark palette', (
    tester,
  ) async {
    const surface = Color(0xff223246);
    const text = Color(0xffedf1f2);
    const muted = Color(0xffa9b6c6);
    const accent = Color(0xffd8f15a);
    const selectedText = Color(0xff111a2c);
    const availableSurface = Color(0xff304052);
    const lockedSurface = Color(0xff1b2939);
    final storyId = stories.first.id;
    final number = firstAdEpisode.toString().padLeft(2, '0');

    Color? textColor(Finder label) {
      final style = tester.widget<Text>(label).style;
      return style?.color ??
          DefaultTextStyle.of(tester.element(label)).style.color;
    }

    void expectSurface(Finder content) {
      final material = find.ancestor(
        of: content,
        matching: find.byType(Material),
      );
      expect(tester.widget<Material>(material.first).color, surface);
    }

    void expectEpisodeColors(Finder cell, Color background, Color foreground) {
      final material = find.descendant(
        of: cell,
        matching: find.byType(Material),
      );
      final label = find.descendant(of: cell, matching: find.byType(Text));
      expect(tester.widget<Material>(material).color, background);
      expect(textColor(label), foreground);
    }

    Finder episodeCell(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    await start(tester);
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Dark appearance'));
    expect(library.dark, isTrue);
    await tap(tester, find.text('Discover'));
    await tap(tester, find.text('Start watching'));
    await tap(tester, find.text('All episodes'));

    final current = find.text('Current episode 1');
    final selected = episodeCell('Episode 1');
    final locked = episodeCell('Episode $firstAdEpisode, locked');
    expectSurface(current);
    expect(textColor(current), text);
    expect(tester.widget<Semantics>(selected).properties.selected, isTrue);
    expectEpisodeColors(selected, accent, selectedText);
    expectEpisodeColors(episodeCell('Episode 2'), availableSurface, text);
    expectEpisodeColors(locked, lockedSurface, muted);

    await tap(tester, locked);
    final title = find.text('Unlock episode $number');
    final button = find.widgetWithText(FilledButton, 'Watch ad to unlock');
    expectSurface(title);
    expect(textColor(title), text);
    expect(
      tester.widget<FilledButton>(button).style?.backgroundColor?.resolve({}),
      accent,
    );

    final ad = Completer<bool>();
    showAd = () => ad.future;
    await tester.tap(button);
    await tester.pump();
    final pending = find.text('Preparing ad…');
    expectSurface(pending);
    expect(textColor(pending), muted);
    expect(library.unlockedFor(storyId), isEmpty);

    ad.complete(false);
    await tester.pumpAndSettle();
    final error = find.text(
      'Ad unavailable or closed before completion. Try again.',
    );
    expectSurface(error);
    expect(textColor(error), Theme.of(tester.element(error)).colorScheme.error);
    expect(button, findsOneWidget);
    expect(library.episodeFor(storyId), 1);
    expect(library.unlockedFor(storyId), isEmpty);

    showAd = () async => true;
    await tap(tester, button);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('EPISODE $number'), findsOneWidget);
    expect(library.unlockedFor(storyId), {firstAdEpisode});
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
