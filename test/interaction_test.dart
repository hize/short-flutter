import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/app_language.dart';
import 'package:storyframe/catalog.dart';
import 'package:storyframe/design.dart';
import 'package:storyframe/discover.dart';
import 'package:storyframe/episode_api.dart';
import 'package:storyframe/episode_video.dart';
import 'package:storyframe/l10n/app_localizations.dart';
import 'package:storyframe/legal_web_page.dart';
import 'package:storyframe/library.dart';
import 'package:storyframe/main.dart';
import 'package:storyframe/player.dart';
import 'package:storyframe/profile.dart';
import 'package:storyframe/reporting.dart';
import 'package:storyframe/rewarded_ads.dart';
import 'package:storyframe/rewards_page.dart';
import 'package:storyframe/startup_configuration.dart';
import 'package:storyframe/story.dart';
import 'package:storyframe/timer_actions_api.dart';
import 'package:video_player/video_player.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

void main() {
  late SharedPreferences preferences;
  late Library library;
  late ShowRewardedAd showAd;
  late _TestEpisodeApi episodeApi;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    library = Library(preferences);
    showAd = () async => {'adunit_id': 'test-placement'};
    episodeApi = _TestEpisodeApi();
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
    Future<List<Story>> Function(String keyword)? search,
    AppReporting? reporting,
    TimerActionsApi? timerApi,
    Future<StartupConfiguration>? startupConfiguration,
  }) => Storyframe(
    library: library,
    loadHome: home ?? (_) async => page(stories, cardItems: [stories.first]),
    loadFeed: feed ?? (_) async => page(stories),
    searchStories: search,
    showRewardedAd: () => showAd(),
    episodeApi: episodeApi,
    timerActionsApi: timerApi,
    loadPlaybackUrl: playback,
    reporting: reporting,
    startupConfiguration: startupConfiguration,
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

  Finder startWatching() => find.bySemanticsLabel(RegExp(r'^Start watching,'));

  testWidgets(
    'detail swipes stay within the same series and check each episode',
    (tester) async {
      const short = Story('swipe-story', 'Two-part story', 'Drama', 2, '');
      final requested = <(String, int)>[];
      await start(
        tester,
        application: app(
          library,
          home: (_) async => page([short, stories[1]], cardItems: [short]),
          playback: (story, episode) async {
            requested.add((story.id, episode));
            throw const FormatException('No video in this test.');
          },
        ),
      );
      await tap(tester, startWatching());

      // Both ends of the series are inert, and a valid downward swipe checks
      // access again even after the first episode was already authorized.
      for (final (delta, badge) in [
        (160.0, 'EPISODE 01'),
        (-160.0, 'EPISODE 02'),
        (-160.0, 'EPISODE 02'),
        (160.0, 'EPISODE 01'),
      ]) {
        await tester.dragFrom(const Offset(180, 370), Offset(0, delta));
        await tester.pumpAndSettle();
        expect(find.text(badge), findsOneWidget);
        expect(find.text(short.title), findsOneWidget);
        expect(find.text(stories[1].title), findsNothing);
      }
      expect(episodeApi.checks, [(short.id, 1), (short.id, 2), (short.id, 1)]);
      expect(requested, episodeApi.checks);
      expect(library.episodeFor(short.id), 1);
      await tester.pumpAndSettle(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('detail keeps playing while browsing and paging search stories', (
    tester,
  ) async {
    final previous = VideoPlayerPlatform.instance;
    final videos = _TestVideos();
    VideoPlayerPlatform.instance = videos;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
    const featured = Story('featured', 'First feature', 'Drama', 3, '');
    const regular = Story('regular', 'Regular series', 'Drama', 3, '');
    const later = Story('later', 'Newly loaded series', 'Comedy', 3, '');
    final offsets = <int>[];
    final searches = <String>[];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await tester.pumpWidget(
      app(
        library,
        home: (offset) async {
          offsets.add(offset);
          return offset == 0
              ? page([regular], cardItems: [featured], hasMore: true)
              : page([later], offset: offset);
        },
        playback: (_, _) async => Uri.https('media.example.test', '/video.mp4'),
        search: (keyword) async {
          searches.add(keyword);
          return [later];
        },
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, startWatching());
    final player = find.byType(VideoPlayer);
    final original = tester.widget<VideoPlayer>(player).controller;
    await tap(tester, find.text('Browse'));
    expect(find.text(featured.title), findsOneWidget);
    expect(find.text(regular.title), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).autofocus, isFalse);
    expect(tester.widget<VideoPlayer>(player).controller, same(original));
    expect(original.value.isPlaying, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsNothing);
    expect(tester.widget<VideoPlayer>(player).controller, same(original));
    expect(original.value.isPlaying, isTrue);

    await tap(tester, find.text('Browse'));
    final browser = find.byType(SearchPage);
    final results = find.descendant(
      of: browser,
      matching: find.byType(ListView),
    );
    final loadMore = find.text('Search more stories');
    await tester.scrollUntilVisible(
      loadMore,
      120,
      scrollable: find
          .descendant(of: results, matching: find.byType(Scrollable))
          .first,
    );
    await tap(tester, loadMore);
    expect(offsets, [0, 1]);
    await tester.drag(results, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'newly');
    await tester.pumpAndSettle();
    expect(searches, ['newly']);
    expect(find.text(regular.title), findsNothing);
    expect(tester.widget<VideoPlayer>(player).controller, same(original));
    expect(original.value.isPlaying, isTrue);

    final videoViewport = find.ancestor(
      of: player,
      matching: find.byType(FittedBox),
    );
    expect(tester.widget<FittedBox>(videoViewport).fit, BoxFit.contain);
    for (final (size, insets) in [
      (const Size(678, 466), const FakeViewPadding(right: 102, bottom: 25)),
      (const Size(951, 669), const FakeViewPadding(left: 102, bottom: 25)),
    ]) {
      tester.view.physicalSize = size;
      tester.view.padding = insets;
      tester.view.viewPadding = insets;
      await tester.pumpAndSettle();

      final safeRight = size.width - insets.right;
      final divider = (insets.left + safeRight) / 2;
      final safeBottom = size.height - insets.bottom;
      expect(tester.widget<FittedBox>(videoViewport).fit, BoxFit.cover);
      expect(
        tester.getRect(videoViewport),
        Rect.fromLTRB(insets.left, 0, divider, safeBottom),
      );
      expect(
        tester.getRect(find.byType(SearchPage)),
        Rect.fromLTRB(divider, 0, safeRight, safeBottom),
      );
      expect(tester.widget<VideoPlayer>(player).controller, same(original));
      expect(original.value.isPlaying, isTrue);
    }
    await tap(tester, find.text(later.title));
    expect(find.byType(SearchPage), findsNothing);
    expect(library.mostRecent?.id, later.id);
    expect(episodeApi.checks, [(featured.id, 1), (later.id, 1)]);
    expect(videos.played, [0, 1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('search uses the latest server results and retries errors', (
    tester,
  ) async {
    const match = Story('remote', 'Server ranked result', 'Drama', 3, '');
    const stale = Story('stale', 'Outdated result', 'Drama', 3, '');
    final requests = <(String, Completer<List<Story>>)>[];
    await start(
      tester,
      application: app(
        library,
        search: (keyword) {
          final response = Completer<List<Story>>();
          requests.add((keyword, response));
          return response.future;
        },
      ),
    );
    await tap(tester, find.byTooltip('Search'));
    expect(requests, isEmpty);
    final input = find.byType(TextField);

    await tester.enterText(input, 'first');
    await tester.pump(const Duration(milliseconds: 100));
    expect(requests, isEmpty);
    await tester.pump(const Duration(milliseconds: 250));
    expect(requests.single.$1, 'first');

    await tester.enterText(input, '  second  ');
    await tester.pump(const Duration(milliseconds: 350));
    expect(requests.last.$1, 'second');
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus,
      isTrue,
    );
    requests.last.$2.complete([match]);
    await tester.pumpAndSettle();
    requests.first.$2.complete([stale]);
    await tester.pumpAndSettle();
    expect(find.text(match.title), findsOneWidget);
    expect(find.text(stale.title), findsNothing);

    await tester.enterText(input, 'third');
    await tester.pump(const Duration(milliseconds: 350));
    requests.last.$2.completeError(const FormatException('Bad response'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(requests.map((request) => request.$1), [
      'first',
      'second',
      'third',
      'third',
    ]);
    requests.last.$2.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('No stories found. Try another search.'), findsOneWidget);

    await tester.enterText(input, stories.first.title);
    await tester.pump(const Duration(milliseconds: 350));
    expect(requests.last.$1, stories.first.title);
    requests.last.$2.complete([]);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(StoryTile),
        matching: find.text(stories.first.title),
      ),
      findsOneWidget,
    );

    await tap(tester, find.byTooltip('Clear search'));
    expect(find.text('Explore'), findsOneWidget);
    expect(requests, hasLength(5));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('swiping to an ad-gated episode waits for successful unlock', (
    tester,
  ) async {
    episodeApi.decisionEpisode = 2;
    await start(tester);
    await tap(tester, startWatching());

    await tester.dragFrom(const Offset(180, 370), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(find.text('Unlock episode 02'), findsOneWidget);
    expect(library.episodeFor(stories.first.id), 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('EPISODE 01'), findsOneWidget);
    expect(episodeApi.submissions.map((entry) => entry.episode), [1]);

    await tester.dragFrom(const Offset(180, 370), const Offset(0, -160));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Watch ad to unlock'));
    expect(find.text('EPISODE 02'), findsOneWidget);
    expect(library.episodeFor(stories.first.id), 2);
    expect(episodeApi.checks, [('demo:0', 1), ('demo:0', 2), ('demo:0', 2)]);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('first episode and repeat selection both ask the server', (
    tester,
  ) async {
    episodeApi.decisionEpisode = 1;
    final requested = <int>[];
    await start(
      tester,
      application: app(
        library,
        playback: (_, episode) async {
          requested.add(episode);
          throw const FormatException('No video in this test.');
        },
      ),
    );
    await tap(tester, startWatching());
    expect(episodeApi.checks, [('demo:0', 1)]);
    expect(requested, isEmpty);
    await tap(tester, find.text('Watch ad to unlock'));
    expect(requested, [1]);
    expect(library.unlockedFor('demo:0'), {1});

    await tap(tester, find.text('All episodes'));
    await tap(tester, find.bySemanticsLabel('Episode 1'));
    expect(episodeApi.checks, [('demo:0', 1), ('demo:0', 1)]);
    expect(find.text('Watch ad to unlock'), findsOneWidget);
    await tap(tester, find.text('Watch ad to unlock'));
    expect(episodeApi.submissions.map((entry) => entry.episode), [1, 1]);
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Rewards loads tasks and reads the balance action on tap', (
    tester,
  ) async {
    final timer = _TestTimerApi();
    timer.info['task'] = const TimerPageInfo(
      withdrawAction: TimerAction(TimerActionKind.redPacket, 'balance-packet'),
    );
    await start(
      tester,
      application: app(
        library,
        timerApi: timer,
        startupConfiguration: Future.value(
          StartupConfiguration.fromJson({
            'tabs': [
              {'key': 'home'},
              {'key': 'task'},
              {'key': 'my'},
            ],
          }),
        ),
      ),
    );
    final homeTitleOrigin = tester.getTopLeft(find.byType(Wordmark));
    await tap(tester, find.text('Rewards'));
    final rewardsTitle = find.descendant(
      of: find.byType(PageHeader),
      matching: find.text('Rewards'),
    );
    expect(tester.getTopLeft(rewardsTitle), homeTitleOrigin);
    expect(timer.scenes, ['drama_home', 'task']);
    expect(timer.taskLoads, 1);
    expect(find.text('25.50'), findsOneWidget);
    expect(find.text('Daily task'), findsOneWidget);
    expect(find.text('Watch a drama'), findsOneWidget);
    expect(find.text('1/4'), findsOneWidget);
    expect(
      tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value,
      .25,
    );

    await tap(tester, find.text('25.50'));
    expect(timer.scenes.last, 'task');
    expect(timer.packetReads, ['balance-packet']);
    await tap(tester, find.text('Later'));
    expect(timer.packetOpens.single.$1, 'balance-packet');
    expect(timer.packetOpens.single.$2, isEmpty);
    expect(find.text('1.25 claimed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('1.25 claimed'), findsNothing);

    await tap(tester, find.text('Go'));
    expect(find.text('25.50'), findsNothing);
    expect(timer.scenes.last, 'drama_home');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Rewards fits large balances and wraps at a readable size', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var balanceTaps = 0;

    Future<Finder> showBalance(
      String amount,
      double width,
      double scale,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 844));
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: Scaffold(
            body: RewardsPage(
              key: ValueKey(amount),
              load: () async => RewardsTasks(amount, const []),
              onBalance: () async => balanceTaps++,
              onTask: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final label = find.text(amount);
      expect(
        tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
        isFalse,
      );
      final arrow = find.byIcon(Icons.arrow_forward_rounded);
      expect(tester.getRect(label).right, lessThan(tester.getRect(arrow).left));
      expect(tester.takeException(), isNull);
      return label;
    }

    final regular = await showBalance('25.50', 390, 1);
    expect(tester.getRect(regular).width, tester.getSize(regular).width);

    final large = await showBalance(r'R$ 1.234.567', 430, 1);
    expect(tester.getRect(large).width, lessThan(tester.getSize(large).width));

    final veryLarge = await showBalance(
      '₺123456789012345678901234567,89',
      320,
      2,
    );
    expect(tester.getSize(veryLarge).height, greaterThan(60));
    await tap(tester, veryLarge);
    expect(balanceTaps, 1);
  });

  testWidgets('the startup reward is usable on a narrow dark screen', (
    tester,
  ) async {
    library.dark = true;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final timer = _TestTimerApi();
    timer.info['drama_home'] = const TimerPageInfo(
      autoAction: TimerAction(TimerActionKind.redPacket, 'startup-packet'),
    );
    await start(
      tester,
      application: app(library, timerApi: timer, home: (_) async => page([])),
    );
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    const narrowInsets = FakeViewPadding(top: 34, right: 38, bottom: 14);
    tester.view.padding = narrowInsets;
    tester.view.viewPadding = narrowInsets;
    await tester.binding.setSurfaceSize(const Size(320, 540));
    await tester.pumpAndSettle();

    final dialog = find.byType(Dialog);
    final scroll = find.descendant(
      of: dialog,
      matching: find.byType(SingleChildScrollView),
    );
    final claim = find.text('Claim');
    expect(find.text('Reward amount'), findsOneWidget);
    expect(
      tester.widget<Dialog>(dialog).backgroundColor,
      Palette.forBrightness(Brightness.dark).surface,
    );
    expect(timer.packetOpens, isEmpty);
    for (
      var attempt = 0;
      attempt < 4 && claim.hitTestable().evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(scroll, const Offset(0, -180));
      await tester.pumpAndSettle();
    }
    expect(claim.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tap(tester, claim);
    expect(timer.packetOpens.single.$1, 'startup-packet');
    expect(timer.packetOpens.single.$2, {'adunit_id': 'test-placement'});
    final result = find.text('1.25 claimed');
    expect(result, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.byIcon(Icons.check_rounded)),
      findsOneWidget,
    );
    expect(
      tester.renderObject<RenderParagraph>(result).didExceedMaxLines,
      isFalse,
    );
    expect(tester.takeException(), isNull);
    final resultCard = find.ancestor(
      of: result,
      matching: find.byType(SingleChildScrollView),
    );
    final content = find.ancestor(of: result, matching: find.byType(Row));
    expect(tester.getCenter(resultCard), const Offset(160, 270));
    expect(tester.getCenter(content), const Offset(160, 270));

    const duoInsets = FakeViewPadding(right: 102, bottom: 28);
    tester.view.padding = duoInsets;
    tester.view.viewPadding = duoInsets;
    await tester.binding.setSurfaceSize(const Size(466, 678));
    await tester.pumpAndSettle();
    expect(tester.getCenter(resultCard), const Offset(233, 339));
    expect(tester.getCenter(content), const Offset(233, 339));
    expect(tester.getRect(resultCard).right, lessThanOrEqualTo(364));

    await tester.pump(const Duration(milliseconds: 800));
    expect(result, findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(result, findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a page auto action opens a skip-dialog packet immediately', (
    tester,
  ) async {
    final timer = _TestTimerApi()..skipPacketDialog = true;
    timer.info['search'] = const TimerPageInfo(
      autoAction: TimerAction(TimerActionKind.redPacket, 'search-packet'),
    );
    await start(tester, application: app(library, timerApi: timer));
    await tap(tester, find.byTooltip('Search'));
    expect(timer.scenes, ['drama_home', 'search']);
    expect(timer.packetReads, ['search-packet']);
    expect(timer.packetOpens.single.$1, 'search-packet');
    expect(timer.packetOpens.single.$2, isEmpty);
    expect(find.text('Later'), findsNothing);
    expect(find.text('1.25 claimed'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('1.25 claimed'), findsNothing);
    expect(timer.scenes, ['drama_home', 'search']);
    await tester.pumpWidget(const SizedBox());
  });

  void expectDefaultNavigation({required bool visible}) {
    for (final label in ['Discover', 'Recommend', 'Profile']) {
      expect(find.text(label), visible ? findsOneWidget : findsNothing);
    }
  }

  testWidgets('startup controls tab order, initial tab and back target', (
    tester,
  ) async {
    var feedLoads = 0;
    await start(
      tester,
      application: app(
        library,
        feed: (_) async {
          feedLoads++;
          return page(stories);
        },
        startupConfiguration: Future.value(
          StartupConfiguration.fromJson({
            'tabsV2': [],
            'tabs': [
              {'type': 'my'},
              {'type': 'recommendV2', 'isDefault': true},
            ],
          }),
        ),
      ),
    );
    final profile = find.text('Profile');
    final recommend = find.text('Recommend');
    expect(find.text('Discover'), findsNothing);
    expect(
      tester.getCenter(profile).dx,
      lessThan(tester.getCenter(recommend).dx),
    );
    expect(feedLoads, 1);
    expect(find.text('All episodes'), findsOneWidget);

    await tap(tester, profile);
    expect(find.text('Watch history'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('All episodes'), findsOneWidget);
    expect(feedLoads, 1);
  });

  testWidgets('startup response keeps a tab the user already selected', (
    tester,
  ) async {
    final startup = Completer<StartupConfiguration>();
    await start(
      tester,
      application: app(library, startupConfiguration: startup.future),
    );
    await tap(tester, find.text('Profile'));
    startup.complete(
      StartupConfiguration.fromJson({
        'tabsV2': [
          {'type': 'dramaFeedV4', 'isDefault': true},
          {'type': 'myV2'},
        ],
      }),
    );
    await tester.pumpAndSettle();
    expect(find.text('Discover'), findsNothing);
    expect(find.text('Watch history'), findsOneWidget);
  });

  testWidgets('navigation colors stay consistent across selected tabs', (
    tester,
  ) async {
    ({Color foreground, Color background}) selectedColors(String title) {
      final label = find.text(title);
      final item = find.ancestor(
        of: label,
        matching: find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.selected == true,
        ),
      );
      expect(item, findsOneWidget);
      final icon = find.descendant(of: item, matching: find.byType(Icon));
      final foreground = tester.widget<Text>(label).style!.color!;
      expect(tester.widget<Icon>(icon).color, foreground);

      final background = tester
          .element(item)
          .findAncestorWidgetOfExactType<Material>()!
          .color!;
      final foregroundLuminance = foreground.computeLuminance();
      final backgroundLuminance = background.computeLuminance();
      final contrast =
          (math.max(foregroundLuminance, backgroundLuminance) + .05) /
          (math.min(foregroundLuminance, backgroundLuminance) + .05);
      expect(contrast, greaterThanOrEqualTo(4.5));
      return (foreground: foreground, background: background);
    }

    Future<void> showConfiguredNavigation(
      List<Map<String, Object>> tabs,
    ) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        app(
          library,
          startupConfiguration: Future.value(
            StartupConfiguration.fromJson({'tabsV2': tabs}),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> expectSameColorsAcrossTabs(
      ({Color foreground, Color background}) expected,
    ) async {
      expect(selectedColors('Discover'), expected);
      for (final title in ['Recommend', 'Profile', 'Discover']) {
        await tap(tester, find.text(title));
        expect(selectedColors(title), expected);
      }
    }

    await start(tester);
    final light = selectedColors('Discover');
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Dark appearance'));
    expect(library.dark, isTrue);
    expect(selectedColors('Profile').background, isNot(light.background));
    await tap(tester, find.text('Dark appearance'));
    expect(library.dark, isFalse);

    await showConfiguredNavigation([
      {'type': 'home', 'bottomTabColor': '#1F1F1F'},
      {'type': 'recommend'},
      {'type': 'my'},
    ]);
    await expectSameColorsAcrossTabs(light);

    await showConfiguredNavigation([
      for (final type in ['home', 'recommend', 'my'])
        {'type': type, 'bottomTabColor': '#1F1F1F'},
    ]);
    final configured = selectedColors('Discover');
    expect(configured.background, const Color(0xff1f1f1f));
    await expectSameColorsAcrossTabs(configured);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('falls back to English and keeps the chosen app language', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.localesTestValue = const [
      Locale('de', 'DE'),
      Locale('tr', 'TR'),
    ];
    addTearDown(dispatcher.clearLocalesTestValue);
    library.dispose();
    library = Library(preferences, systemLocale: dispatcher.locale);
    final homeLanguages = <AppLanguage>[];
    final feedLanguages = <AppLanguage>[];
    const turkishStory = Story('tr-story', 'Işıltılı Şehir', 'Dram', 24, '');
    await start(
      tester,
      application: app(
        library,
        home: (_) async {
          homeLanguages.add(library.language);
          return page([
            ...stories,
            if (library.language == AppLanguage.turkish) turkishStory,
          ]);
        },
        feed: (_) async {
          feedLanguages.add(library.language);
          return page(stories);
        },
      ),
    );
    expect(find.text('Search'), findsNothing);
    expect(find.byTooltip('Search'), findsOneWidget);
    expect(tester.getSize(find.byTooltip('Search')), const Size.square(48));
    await tap(tester, find.text('Recommend'));
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Dark appearance'));
    await tap(tester, find.text('Language'));
    await tap(tester, find.text('Español'));
    expect(find.text('Idioma'), findsOneWidget);
    await tap(tester, find.text('Descubrir'));
    await tap(tester, find.byTooltip('Buscar'));
    expect(find.text('Descubre historias'), findsOneWidget);
    expect(find.text('Para ti'), findsNothing);
    await tap(tester, find.byTooltip('Atrás'));
    await tap(tester, find.text('Para ti'));
    await tap(tester, find.text('Todos los episodios'));
    await tap(tester, find.text('Todos los episodios'));
    await tap(tester, find.bySemanticsLabel('Episodio 7'));
    final unlock = find.text('Ver anuncio para desbloquear');
    expect(unlock, findsOneWidget);
    expect(Theme.of(tester.element(unlock)).brightness, Brightness.dark);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.bySemanticsLabel('Volver'));

    await tap(tester, find.text('Perfil'));
    await tap(tester, find.text('Idioma'));
    await tap(tester, find.text('Português (Brasil)'));
    expect(find.text('Descobrir'), findsOneWidget);
    await tap(tester, find.text('Para você'));
    expect(find.text('Todos os episódios'), findsOneWidget);

    final turkish = lookupAppLocalizations(const Locale('tr'));
    await tap(tester, find.text('Perfil'));
    await tap(tester, find.text('Idioma'));
    await tap(tester, find.text('Türkçe'));
    expect(library.language, AppLanguage.turkish);
    expect(find.text(turkish.profileLanguage), findsOneWidget);
    await tap(tester, find.text(turkish.navigationDiscover));
    await tap(tester, find.byTooltip(turkish.searchButton));
    expect(find.text(turkish.searchTitle), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'IŞILTILI ŞEHİR');
    await tester.pumpAndSettle();
    expect(find.text(turkishStory.title), findsOneWidget);
    await tap(tester, find.byTooltip(turkish.navigationBack));
    await tap(tester, find.text(turkish.navigationRecommend));
    expect(find.text(turkish.playerAllEpisodes), findsOneWidget);
    expect(homeLanguages, AppLanguage.values);
    expect(feedLanguages, AppLanguage.values);

    await tester.pumpWidget(const SizedBox());
    await preferences.reload();
    final restored = Library(
      preferences,
      systemLocale: const Locale('es', 'MX'),
    );
    await tester.pumpWidget(app(restored));
    await tester.pumpAndSettle();
    expect(restored.language, AppLanguage.turkish);
    expect(find.text(turkish.navigationDiscover), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byTooltip(turkish.searchButton))).brightness,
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
          (strings.profileClearCache, '—'),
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
    final [first, second, last, regular] = stories.take(4).toList();
    await start(
      tester,
      application: app(
        library,
        home: (_) async => page([regular], cardItems: [first, second, last]),
      ),
    );
    final carousel = find.byType(PageView);
    expect(carousel, findsOneWidget);
    final grid = find.ancestor(
      of: find.text(regular.title),
      matching: find.byType(Wrap),
    );
    void expectAlignedEdges() {
      final carouselBounds = tester.getRect(carousel);
      final gridBounds = tester.getRect(grid);
      expect(carouselBounds.left, closeTo(gridBounds.left, .1));
      expect(carouselBounds.right, closeTo(gridBounds.right, .1));
    }

    final viewport = tester.getRect(carousel);
    expectAlignedEdges();
    expect(
      viewport.height,
      lessThanOrEqualTo(tester.getSize(find.byType(Scaffold)).height / 3),
    );
    Finder poster(Story story) => find.descendant(
      of: carousel,
      matching: find.byWidgetPredicate(
        (widget) => widget is StoryCover && widget.source == story.image,
      ),
    );
    void expectCentered(Story story) {
      expect(
        tester.getCenter(poster(story)).dx,
        closeTo(tester.getCenter(carousel).dx, .1),
      );
      expect(
        find.bySemanticsLabel('Start watching, ${story.title}'),
        findsOneWidget,
      );
    }

    expect(find.text(regular.title), findsOneWidget);
    expect(poster(regular), findsNothing);
    expectCentered(first);
    final center = tester.getRect(poster(first));
    final left = tester.getRect(poster(last));
    final right = tester.getRect(poster(second));
    expect(left.left, lessThan(viewport.left));
    expect(left.right, greaterThan(viewport.left));
    expect(right.left, lessThan(viewport.right));
    expect(right.right, greaterThan(viewport.right));
    expect(center.height, greaterThan(left.height));
    expect(center.height, greaterThan(right.height));

    await tester.tapAt(left.intersect(viewport).center);
    await tester.pumpAndSettle();
    expectCentered(last);
    expect(library.history, isEmpty);

    await tester.binding.setSurfaceSize(const Size(669, 951));
    await tester.pumpAndSettle();
    expectAlignedEdges();
    expectCentered(last);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expectAlignedEdges();
    expectCentered(last);

    final fraction = tester
        .widget<PageView>(carousel)
        .controller!
        .viewportFraction;
    final swipe = Offset(-viewport.width * fraction * .85, 0);
    await tester.drag(carousel, swipe);
    await tester.pumpAndSettle();
    expectCentered(first);
    await tester.drag(carousel, swipe);
    await tester.pumpAndSettle();
    expectCentered(second);
    await tap(tester, startWatching());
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
    expect(startWatching(), findsNothing);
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
    await tap(tester, find.bySemanticsLabel('Episode 7'));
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
      'playback',
      'episode_unlock',
      'playback',
      'feed',
    ]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('submits valid feedback once and rejects invalid entries', (
    tester,
  ) async {
    final payloads = <Map<String, Object?>>[];
    final reporting = AppReporting(preferences, (events) async {
      payloads.addAll(events);
    });
    Iterable<Map<String, Object?>> feedbackReports() =>
        payloads.where((event) => event['event'] == 'feedbackContent');
    Finder fieldWithHint(String hint) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
    );

    await start(tester, application: app(library, reporting: reporting));
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('Help & feedback'));

    final submit = find.text('Submit feedback');
    await tap(tester, submit);
    expect(find.text('Enter your feedback.'), findsOneWidget);
    await reporting.flush();
    expect(feedbackReports(), isEmpty);

    await tap(tester, find.text('General feedback'));
    await tap(tester, find.text('Playback issue').last);
    final content = fieldWithHint('Share your thoughts');
    final email = fieldWithHint('For a reply');
    const message = 'Playback stopped before the episode ended.';
    const address = 'viewer@example.com';
    await tester.enterText(content, message);
    await tester.enterText(email, 'not-an-email');
    await tap(tester, submit);
    expect(find.text('Enter a valid email.'), findsOneWidget);
    await reporting.flush();
    expect(feedbackReports(), isEmpty);

    await tester.enterText(email, address);
    await tap(tester, submit);
    expect(find.text('Thanks for your feedback.'), findsOneWidget);
    expect(tester.widget<TextField>(content).controller!.text, isEmpty);
    expect(tester.widget<TextField>(email).controller!.text, isEmpty);
    await reporting.flush();

    final reports = feedbackReports();
    expect(reports, hasLength(1));
    expect(reports.single['action'], 'click');
    expect(reports.single['page'], 'feedback');
    expect(reports.single['context'], {
      'topic': 'playback',
      'content': message,
      'email': address,
    });
    await tester.pumpAndSettle(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opens both legal documents and returns to About', (
    tester,
  ) async {
    final payloads = <Map<String, Object?>>[];
    final reporting = AppReporting(preferences, (events) async {
      payloads.addAll(events);
    });
    await start(tester, application: app(library, reporting: reporting));
    await tap(tester, find.text('Profile'));
    await tap(tester, find.text('About'));

    final about = find.byWidgetPredicate(
      (widget) => widget is ProfileDetail && widget.page == ProfilePage.about,
    );
    expect(about, findsOneWidget);
    expect(find.text('1.0 (261204)'), findsOneWidget);
    final legalPage = find.byType(LegalWebPage);
    for (final (label, url) in const [
      ('User Agreement', 'https://shortplaylets.com/terms.html'),
      ('Privacy policy', 'https://shortplaylets.com/privacy.html'),
    ]) {
      await tap(tester, find.text(label));
      expect(legalPage, findsOneWidget);
      expect(
        tester.widget<LegalWebPage>(legalPage).document.url.toString(),
        url,
      );
      final strings = AppLocalizations.of(tester.element(legalPage));
      expect(find.text(strings.webPageLoadFailed), findsOneWidget);

      await tap(
        tester,
        find.descendant(of: legalPage, matching: find.byTooltip('Back')),
      );
      expect(legalPage, findsNothing);
      expect(about, findsOneWidget);
    }

    await reporting.flush();
    final pages = payloads
        .where((event) => event['event'] == 'viewAppear')
        .map((event) => event['page'])
        .where(const {'about', 'user_agreement', 'privacy_policy'}.contains);
    expect(pages, [
      'about',
      'user_agreement',
      'about',
      'privacy_policy',
      'about',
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

    void expectSearchToUseSafeArea() {
      expectDefaultNavigation(visible: false);
      expect(
        tester.getBottomLeft(find.byType(SearchPage)).dy,
        closeTo(
          tester.view.physicalSize.height - tester.view.padding.bottom,
          .1,
        ),
      );
    }

    await display(
      const Size(466, 678),
      const FakeViewPadding(right: 102, bottom: 28),
    );
    await tester.pumpWidget(app(library));
    await tester.pumpAndSettle();
    final watch = find.text('Recommend');
    final search = find.byTooltip('Search');
    expect(tester.getRect(search).right, lessThanOrEqualTo(364));
    expect(tester.getCenter(watch).dy, greaterThan(560));
    await tap(tester, search);
    await tester.enterText(find.byType(TextField), 'rain');
    await tester.pumpAndSettle();
    expectSearchToUseSafeArea();

    await display(
      const Size(669, 951),
      const FakeViewPadding(top: 50, right: 20, bottom: 30),
    );
    expect(find.text('rain'), findsOneWidget);
    expect(find.text('After the Rain'), findsOneWidget);
    expectSearchToUseSafeArea();

    await display(
      const Size(951, 669),
      const FakeViewPadding(right: 102, bottom: 25),
    );
    expect(find.text('rain'), findsOneWidget);
    expectSearchToUseSafeArea();
    expect(
      tester.getRect(find.byType(TextField)).right,
      lessThanOrEqualTo(849),
    );

    await display(
      const Size(951, 669),
      const FakeViewPadding(left: 102, bottom: 25),
    );
    expectSearchToUseSafeArea();
    expect(
      tester.getRect(find.byType(TextField)).left,
      greaterThanOrEqualTo(102),
    );
    expect(find.text('After the Rain'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expectDefaultNavigation(visible: true);
    expect(search, findsOneWidget);
    expect(tester.getRect(watch).left, greaterThanOrEqualTo(102));
    expect(tester.getCenter(watch).dx, lessThan(190));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('keeps Profile content below the Duo top safe area', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    void display(Size size, FakeViewPadding safe) {
      tester.view.physicalSize = size;
      tester.view.padding = safe;
      tester.view.viewPadding = safe;
    }

    const cover = FakeViewPadding(right: 102, bottom: 28);
    display(const Size(466, 678), cover);
    await tester.pumpWidget(app(library));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Profile'));

    final profile = find.byType(Profile);
    final strings = AppLocalizations.of(tester.element(profile));
    final heading = find.descendant(
      of: profile,
      matching: find.text(strings.profileSpace),
    );
    expect(tester.getTopLeft(heading).dy, greaterThanOrEqualTo(cover.top + 28));

    const unfolded = FakeViewPadding(top: 50, right: 20, bottom: 30);
    display(const Size(669, 951), unfolded);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(heading).dy,
      greaterThanOrEqualTo(unfolded.top + 28),
    );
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

  testWidgets('fills the Duo playback area inside side status bars', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    void display(Size size, FakeViewPadding safe) {
      tester.view.physicalSize = size;
      tester.view.padding = safe;
      tester.view.viewPadding = safe;
    }

    final cover = find.descendant(
      of: find.byType(StoryPlayer),
      matching: find.byType(StoryCover),
    );
    final progress = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics && widget.properties.label == 'Preview progress',
    );

    void expectViewport(Size size, FakeViewPadding safe) {
      final viewport = Rect.fromLTRB(
        safe.left,
        0,
        size.width - safe.right,
        size.height,
      );
      expect(tester.getRect(cover), viewport);
      expect(tester.widget<StoryCover>(cover).fit, BoxFit.cover);
      final progressBounds = tester.getRect(progress);
      expect(progressBounds.left, viewport.left);
      expect(progressBounds.right, viewport.right);
      expect(progressBounds.bottom, viewport.bottom);
    }

    const folded = Size(466, 678);
    const foldedSafe = FakeViewPadding(right: 102, bottom: 28);
    display(folded, foldedSafe);
    await tester.pumpWidget(app(library));
    await tester.pumpAndSettle();
    await tap(tester, startWatching());
    expectViewport(folded, foldedSafe);

    const unfolded = Size(669, 951);
    const unfoldedSafe = FakeViewPadding(
      left: 17,
      top: 50,
      right: 30,
      bottom: 30,
    );
    display(unfolded, unfoldedSafe);
    await tester.pumpAndSettle();
    expectViewport(unfolded, unfoldedSafe);

    expect(find.byIcon(Icons.list_rounded), findsNothing);
    final back = tester.getRect(find.bySemanticsLabel('Back'));
    final episodes = tester.getRect(find.bySemanticsLabel('Episodes'));
    expect(back.left, greaterThanOrEqualTo(unfoldedSafe.left));
    expect(back.top, greaterThanOrEqualTo(unfoldedSafe.top));
    expect(
      episodes.right,
      lessThanOrEqualTo(unfolded.width - unfoldedSafe.right),
    );

    const rotated = Size(951, 669);
    const rotatedSafe = FakeViewPadding(left: 102, bottom: 25);
    display(rotated, rotatedSafe);
    await tester.pumpAndSettle();
    expectViewport(rotated, rotatedSafe);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('retains the player and episode sheet as the Duo unfolds', (
    tester,
  ) async {
    await start(tester);
    await tester.binding.setSurfaceSize(const Size(466, 678));
    await tester.pumpAndSettle();
    await tap(tester, startWatching());
    await tap(tester, find.text('All episodes'));
    await tester.binding.setSurfaceSize(const Size(669, 951));
    await tester.pumpAndSettle();
    expect(find.text('YOUR STORY'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Episode 7'));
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
    'dismisses the picker and loads the locked episode after ad loading fails',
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
      await tap(tester, startWatching());
      expect(requested, [('demo:0', 1)]);
      await tap(tester, find.text('All episodes'));
      final lockedEpisode = find.bySemanticsLabel('Episode 7');
      await tester.ensureVisible(lockedEpisode);
      await tester.tap(lockedEpisode);
      await tester.pump();
      expect(find.text('YOUR STORY'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Unlock episode 07'), findsOneWidget);
      expect(requested, [('demo:0', 1)]);
      showAd = () async => throw StateError('Ad failed to load.');
      await tap(tester, find.text('Watch ad to unlock'));
      expect(requested, [('demo:0', 1), ('demo:0', 7)]);
      expect(library.unlockedFor('demo:0'), {1, 7});
      expect(episodeApi.submissions.last.ad, isEmpty);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.binding.setSurfaceSize(const Size(669, 951));
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(requested, [('demo:0', 1), ('demo:0', 7)]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final showAdFirst in [false, true]) {
    testWidgets('unlocks directly with showAd=$showAdFirst', (tester) async {
      episodeApi.decision = EpisodeUnlockDecision(
        showAd: showAdFirst,
        style: EpisodeUnlockStyle.directAd,
      );
      var adCalls = 0;
      showAd = () async {
        adCalls++;
        return {'rewardState': 0, 'adunit_id': 'test-placement'};
      };

      await start(tester);
      await tap(tester, startWatching());
      episodeApi.unlockCount = 2;
      await tap(tester, find.text('All episodes'));
      await tap(tester, find.bySemanticsLabel('Episode 7'));

      expect(episodeApi.checks, [('demo:0', 1), ('demo:0', 7)]);
      expect(adCalls, showAdFirst ? 1 : 0);
      expect(episodeApi.submissions.last.ad, {
        if (showAdFirst) ...{'rewardState': 0, 'adunit_id': 'test-placement'},
      });
      expect(find.text('Unlock episode 07'), findsNothing);
      expect(find.text('EPISODE 07'), findsOneWidget);
      expect(library.unlockedFor('demo:0'), {1, 7, 8});
      await tester.pumpAndSettle(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final action in ['Claim test reward', 'Skip test reward']) {
    testWidgets('reward prompt submits an unlock on $action', (tester) async {
      episodeApi.decision = const EpisodeUnlockDecision(
        showAd: true,
        style: EpisodeUnlockStyle.reward,
        rewardAmount: '0.25',
        claimLabel: 'Claim test reward',
        cancelLabel: 'Skip test reward',
      );
      var adCalls = 0;
      showAd = () async {
        adCalls++;
        return const {};
      };
      await start(tester);
      await tap(tester, startWatching());
      await tap(tester, find.text('All episodes'));
      await tap(tester, find.bySemanticsLabel('Episode 7'));

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('0.25'), findsOneWidget);
      expect(episodeApi.submissions.map((request) => request.episode), [1]);
      await tap(tester, find.text(action));

      expect(episodeApi.submissions.last.ad, isEmpty);
      expect(adCalls, 0);
      expect(find.text('EPISODE 07'), findsOneWidget);
      expect(library.unlockedFor('demo:0'), {1, 7});
      await tester.pumpAndSettle(const Duration(seconds: 3));
      await tester.pumpWidget(const SizedBox());
    });
  }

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

    Future<void> tapWhileLoading(Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }

    void expectEpisodeHeader(String number) {
      final back = find.bySemanticsLabel('Back');
      final label = find.text('EPISODE $number');
      expect(label, findsOneWidget);
      expect(find.text('NOW PLAYING'), findsNothing);
      expect(tester.widget<Text>(label).style?.color, Colors.white);

      final backBounds = tester.getRect(back);
      final labelBounds = tester.getRect(label);
      expect(backBounds.size, const Size.square(44));
      expect(tester.getSemantics(back).rect.size, backBounds.size);
      expect(labelBounds.left, closeTo(backBounds.right + 8, 0.1));
      expect(labelBounds.center.dy, closeTo(backBounds.center.dy, 0.1));

      final row = tester.element(back).findAncestorWidgetOfExactType<Row>()!;
      final backgrounds = find.descendant(
        of: find.byWidget(row),
        matching: find.byWidgetPredicate(
          (widget) => widget is DecoratedBox || widget is ColoredBox,
        ),
      );
      expect(find.ancestor(of: label, matching: backgrounds), findsNothing);
    }

    await tapWhileLoading(startWatching());
    expectEpisodeHeader('01');
    await tapWhileLoading(find.text('All episodes'));
    expect(find.text('Current episode 1'), findsOneWidget);
    await tapWhileLoading(find.bySemanticsLabel('Episode 2'));
    expectEpisodeHeader('02');
    expect(find.text('EPISODE 01'), findsNothing);
    expect(pending.keys, [1, 2]);

    await tapWhileLoading(find.text('All episodes'));
    expect(find.text('Current episode 2'), findsOneWidget);
    await tapWhileLoading(find.bySemanticsLabel('Episode 5'));
    expect(pending.keys, [1, 2, 5]);
    await tester.binding.setSurfaceSize(const Size(466, 410));
    pending[1]!.completeError(const FormatException('Stale first request.'));
    pending[2]!.completeError(const FormatException('Stale second request.'));
    await tester.pump();
    final current = find.text('EPISODE 05');
    expectEpisodeHeader('05');
    expect(tester.getRect(current).bottom, lessThan(145));
    final spinner = find.byType(CircularProgressIndicator);
    expect(spinner, findsOneWidget);
    final progress = tester.widget<CircularProgressIndicator>(spinner);
    expect(progress.value, isNull);
    expect(progress.semanticsLabel, 'Loading episode…');
    expect(find.text('Loading episode…'), findsNothing);
    expect(find.text('Retry playback'), findsNothing);

    await tapWhileLoading(find.bySemanticsLabel('Episodes'));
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
    expect(spinner, findsNothing);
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
    await tap(tester, startWatching());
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
    expect(find.text('NOW PLAYING'), findsNothing);
    expect(find.byIcon(Icons.list_rounded), findsOneWidget);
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

  testWidgets('slow video startup does not discard a valid playback link', (
    tester,
  ) async {
    final previous = VideoPlayerPlatform.instance;
    final videos = _TestVideos(autoInitialize: false);
    VideoPlayerPlatform.instance = videos;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
    final video = EpisodeVideo(onCompleted: () {});
    var requests = 0;

    try {
      final loading = video.load(() async {
        requests++;
        return Uri.https('media.example.test', '/video.mp4');
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 22));
      expect(requests, 1);
      expect(video.status, EpisodeVideoStatus.loading);
      videos.initializeVideo(0);
      await tester.pump();
      await loading;
      expect(video.status, EpisodeVideoStatus.ready);
      expect(videos.played, [0]);
    } finally {
      video.dispose();
      await tester.pump();
    }
  });

  testWidgets('fetches a fresh playback link after a media connection drops', (
    tester,
  ) async {
    final previous = VideoPlayerPlatform.instance;
    final videos = _TestVideos(
      firstError: PlatformException(
        code: 'VideoError',
        message: 'The network connection was lost.',
      ),
    );
    VideoPlayerPlatform.instance = videos;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
    final requests = <int>[];
    await start(
      tester,
      application: app(
        library,
        playback: (_, episode) async {
          requests.add(episode);
          return Uri.https('media.example.test', '/video.m3u8');
        },
      ),
    );
    await tap(tester, startWatching());

    expect(requests, [1, 1]);
    expect(episodeApi.checks, [('demo:0', 1)]);
    expect(find.text('Retry playback'), findsNothing);
    expect(videos.played, [1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reports each completed detail and feed video once', (
    tester,
  ) async {
    final previous = VideoPlayerPlatform.instance;
    final videos = _TestVideos();
    VideoPlayerPlatform.instance = videos;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
    await start(
      tester,
      application: app(
        library,
        playback: (_, _) async => Uri.https('example.com', '/video.mp4'),
      ),
    );

    await tap(tester, startWatching());
    videos.finish(0);
    videos.finish(0);
    await tester.pumpAndSettle();
    expect(episodeApi.completions, [
      (id: 'demo:0', episode: 1, fromFeed: false),
    ]);
    expect(find.text('EPISODE 02'), findsOneWidget);
    expect(episodeApi.checks, [('demo:0', 1), ('demo:0', 2)]);
    expect(videos.played, [0, 1]);
    await tap(tester, find.bySemanticsLabel('Back'));
    await tap(tester, find.text('Recommend'));
    videos.finish(2);
    videos.finish(2);
    await tester.pumpAndSettle();
    expect(episodeApi.completions, [
      (id: 'demo:0', episode: 1, fromFeed: false),
      (id: 'demo:0', episode: 2, fromFeed: true),
    ]);
    expect(find.text(stories[1].title), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('detail autoplays through the final episode while browsing', (
    tester,
  ) async {
    final previous = VideoPlayerPlatform.instance;
    final videos = _TestVideos();
    VideoPlayerPlatform.instance = videos;
    addTearDown(() => VideoPlayerPlatform.instance = previous);
    const twoPart = Story('two-part', 'Two part series', 'Drama', 2, '');
    episodeApi.decisionEpisode = 2;
    await start(
      tester,
      application: app(
        library,
        home: (_) async => page([stories[1]], cardItems: [twoPart]),
        playback: (_, _) async => Uri.https('example.com', '/video.mp4'),
      ),
    );

    await tap(tester, startWatching());
    await tap(tester, find.text('Browse'));
    videos.finish(0);
    await tester.pumpAndSettle();
    expect(find.text('Unlock episode 02'), findsOneWidget);
    expect(library.episodeFor(twoPart.id), 1);
    expect(videos.played, [0]);

    await tap(tester, find.text('Watch ad to unlock'));
    expect(find.byType(SearchPage), findsOneWidget);
    expect(library.episodeFor(twoPart.id), 2);
    expect(videos.played, [0, 1]);

    videos.finish(1);
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(library.mostRecent?.id, twoPart.id);
    expect(episodeApi.checks, [(twoPart.id, 1), (twoPart.id, 2)]);
    expect(episodeApi.completions, [
      (id: twoPart.id, episode: 1, fromFeed: false),
      (id: twoPart.id, episode: 2, fromFeed: false),
    ]);
    expect(videos.played, [0, 1]);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('omits home categories and preserves title and genre search', (
    tester,
  ) async {
    await start(tester);
    expect(find.text('Find your mood'), findsNothing);
    expect(find.text('Mystery'), findsNothing);
    expect(find.textContaining('Romance ·'), findsNothing);
    expect(find.textContaining('Drama ·'), findsNothing);
    expect(find.text('A Second First Kiss'), findsWidgets);
    expect(find.text('The Other Side of Us'), findsOneWidget);
    await tap(tester, find.byTooltip('Search'));
    expect(find.text('Discover stories'), findsOneWidget);
    const query = '  rOmAnCe   RAIN  ';
    await tester.enterText(find.byType(TextField), query);
    await tester.pumpAndSettle();
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('After the Rain'), findsOneWidget);
    expect(find.text('A Second First Kiss'), findsNothing);
    expect(find.text('The Last Secret'), findsNothing);
    await tap(tester, find.text('After the Rain'));
    expect(find.text('EPISODE 01'), findsOneWidget);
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
    await tap(tester, find.bySemanticsLabel('Episode 7'));
    expect(find.text('Unlock episode 07'), findsOneWidget);
    expect(find.text('YOUR STORY'), findsNothing);
    episodeApi.rejectUnlock = true;
    await tap(tester, find.text('Watch ad to unlock'));
    expect(find.text('Unlock episode 07'), findsOneWidget);
    expect(library.episodeFor(stories[0].id), 6);
    expect(library.unlockedFor(stories[0].id), {1, 6});
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    episodeApi.rejectUnlock = false;
    expect(find.text('Unlock episode 07'), findsNothing);
    expect(find.text('YOUR STORY'), findsNothing);
    await tap(tester, find.text('All episodes'));
    await tap(tester, find.bySemanticsLabel('Episode 7'));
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
    expect(restored.unlockedFor('demo:0'), {1, 6, 7});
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
    expectDefaultNavigation(visible: false);
    await tap(tester, find.byTooltip('Back'));
    expect(find.byType(Profile), findsOneWidget);
    expectDefaultNavigation(visible: true);
    await tap(tester, find.text('My list'));
    expect(find.textContaining('Your list is empty.'), findsOneWidget);
    await tap(tester, find.text('Discover'));
    await tap(tester, find.byTooltip('Search'));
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
    expectDefaultNavigation(visible: false);
    await tap(tester, find.text('After the Rain'));
    expect(find.text('EPISODE 05'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Back'));
    expect(find.text('Watch history'), findsOneWidget);
    expectDefaultNavigation(visible: false);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Continue watching'), findsOneWidget);
    expectDefaultNavigation(visible: true);
    await tap(tester, find.text('Profile'));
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
    final storyId = stories.first.id;
    const number = '07';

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
    await tap(tester, startWatching());
    await tap(tester, find.text('All episodes'));

    final current = find.text('Current episode 1');
    final selected = episodeCell('Episode 1');
    final episode = episodeCell('Episode 7');
    expectSurface(current);
    expect(textColor(current), text);
    expect(tester.widget<Semantics>(selected).properties.selected, isTrue);
    expectEpisodeColors(selected, accent, selectedText);
    expectEpisodeColors(episodeCell('Episode 2'), availableSurface, text);
    expectEpisodeColors(episode, availableSurface, text);

    await tap(tester, episode);
    final title = find.text('Unlock episode $number');
    final button = find.widgetWithText(FilledButton, 'Watch ad to unlock');
    final description = find.text(
      'Watch a short ad to unlock this episode and continue the story.',
    );
    expectSurface(title);
    expect(textColor(title), text);
    final lock = find.byIcon(Icons.lock_outline_rounded);
    expect(tester.widget<Icon>(lock).color, accent);
    expect(tester.getRect(lock).right, lessThan(tester.getRect(title).left));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(52));
    expect(
      tester.getTopLeft(description).dy,
      greaterThan(tester.getBottomLeft(button).dy),
    );
    expect(tester.widget<Text>(description).textAlign, TextAlign.center);
    expect(
      tester.widget<FilledButton>(button).style?.backgroundColor?.resolve({}),
      accent,
    );

    final ad = Completer<Map<String, Object?>>();
    showAd = () => ad.future;
    await tester.tap(button);
    await tester.pump();
    final pending = find.text('Preparing ad…');
    expectSurface(pending);
    expect(textColor(pending), muted);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(button, findsNothing);
    expect(library.unlockedFor(storyId), {1});

    episodeApi.rejectUnlock = true;
    ad.complete({'adunit_id': 'test-placement', 'rewardState': 0});
    await tester.pumpAndSettle();
    final error = find.text('Could not unlock this episode. Try again.');
    expectSurface(error);
    expect(textColor(error), Theme.of(tester.element(error)).colorScheme.error);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(button, findsOneWidget);
    expect(library.episodeFor(storyId), 1);
    expect(library.unlockedFor(storyId), {1});

    episodeApi.rejectUnlock = false;
    await tap(tester, button);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('EPISODE $number'), findsOneWidget);
    expect(library.unlockedFor(storyId), {1, 7});
    expect(episodeApi.submissions.skip(1).map((request) => request.ad), [
      {'adunit_id': 'test-placement', 'rewardState': 0},
      {'adunit_id': 'test-placement', 'rewardState': 0},
    ]);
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
    await tap(tester, find.byTooltip('Search'));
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

  test('first launch resolves supported regional locales by language', () {
    for (final (locale, expected) in const [
      (Locale('en', 'GB'), AppLanguage.english),
      (Locale('es', 'MX'), AppLanguage.spanish),
      (Locale('pt', 'PT'), AppLanguage.portuguese),
      (Locale('tr', 'CY'), AppLanguage.turkish),
      (Locale('ja', 'JP'), AppLanguage.english),
    ]) {
      final launched = Library(preferences, systemLocale: locale);
      addTearDown(launched.dispose);
      expect(launched.language, expected, reason: locale.toLanguageTag());
    }
  });

  test(
    'library writes retain system language behavior until a manual choice',
    () async {
      final automatic = Library(
        preferences,
        systemLocale: const Locale('es', 'MX'),
      );
      addTearDown(automatic.dispose);
      expect(automatic.language, AppLanguage.spanish);
      automatic.open(stories.first);
      automatic.toggleTheme();
      await Future<void>.delayed(Duration.zero);
      await preferences.reload();

      final restarted = Library(
        preferences,
        systemLocale: const Locale('en', 'AU'),
      );
      addTearDown(restarted.dispose);
      expect(restarted.language, AppLanguage.english);
      expect(restarted.history, [stories.first.id]);
      expect(restarted.dark, isTrue);

      restarted.setLanguage(AppLanguage.english);
      await Future<void>.delayed(Duration.zero);
      await preferences.reload();
      final chosen = Library(
        preferences,
        systemLocale: const Locale('tr', 'TR'),
      );
      addTearDown(chosen.dispose);
      expect(chosen.language, AppLanguage.english);
    },
  );

  test(
    'legacy stored language migrates explicit non-English choices',
    () async {
      const storageKey = 'storyframe.library.v1';
      await preferences.setString(storageKey, '{"language":"en"}');
      final legacyDefault = Library(
        preferences,
        systemLocale: const Locale('tr', 'TR'),
      );
      addTearDown(legacyDefault.dispose);
      expect(legacyDefault.language, AppLanguage.turkish);

      for (final chosen in [
        AppLanguage.spanish,
        AppLanguage.portuguese,
        AppLanguage.turkish,
      ]) {
        await preferences.setString(
          storageKey,
          '{"language":"${chosen.code}"}',
        );
        final legacy = Library(
          preferences,
          systemLocale: const Locale('en', 'GB'),
        );
        addTearDown(legacy.dispose);
        expect(legacy.language, chosen);
        legacy.toggleTheme();
        await Future<void>.delayed(Duration.zero);
        await preferences.reload();
        final migrated = Library(
          preferences,
          systemLocale: const Locale('en', 'US'),
        );
        addTearDown(migrated.dispose);
        expect(migrated.language, chosen);
      }
    },
  );

  test('keeps the old resume position without granting episode access', () async {
    await preferences.setString(
      'storyframe.library.v1',
      '{"current":0,"saved":[0],"history":[0],"episodes":{"0":8},"unlocked":{"1":[9]}}',
    );
    final restored = Library(preferences);
    expect(restored.history, ['demo:0']);
    expect(restored.saved, {'demo:0'});
    expect(restored.episodeFor('demo:0'), 8);
    expect(restored.previewEpisodeFor('demo:0'), 1);
    expect(restored.unlockedFor('demo:0'), isEmpty);
    expect(restored.unlockedFor('demo:1'), isEmpty);
    restored.dispose();
  });
}

class _TestEpisodeApi extends Fake implements EpisodeApi {
  EpisodeUnlockDecision decision = const EpisodeUnlockDecision(
    showAd: true,
    style: EpisodeUnlockStyle.standard,
  );
  int decisionEpisode = 7;
  bool rejectUnlock = false;
  int unlockCount = 1;
  final checks = <(String, int)>[];
  final submissions = <({String id, int episode, Map<String, Object?> ad})>[];
  final completions = <({String id, int episode, bool fromFeed})>[];

  @override
  Future<EpisodeUnlockDecision> tryUnlock(Story story, int episode) async {
    checks.add((story.id, episode));

    return episode == decisionEpisode
        ? decision
        : const EpisodeUnlockDecision(
            showAd: false,
            style: EpisodeUnlockStyle.standard,
          );
  }

  @override
  Future<int> unlock(Story story, int episode, Map<String, Object?> ad) async {
    submissions.add((id: story.id, episode: episode, ad: ad));
    if (rejectUnlock) throw const FormatException('Unlock rejected.');
    return unlockCount;
  }

  @override
  Future<void> reportCompleted(
    Story story,
    int episode, {
    required bool fromFeed,
  }) async {
    completions.add((id: story.id, episode: episode, fromFeed: fromFeed));
  }
}

class _TestTimerApi extends Fake implements TimerActionsApi {
  int taskLoads = 0;
  bool skipPacketDialog = false;
  final info = <String, TimerPageInfo>{};
  final scenes = <String>[];
  final packetReads = <String>[];
  final packetOpens = <(String, Map<String, Object?>)>[];

  @override
  Future<TimerPageInfo> pageInfo(String scene) async {
    scenes.add(scene);
    return info[scene] ?? const TimerPageInfo();
  }

  @override
  Future<RewardsTasks> tasks() async {
    taskLoads++;
    return const RewardsTasks('25.50', [
      RewardTask(
        title: '<b>Daily task</b>',
        description: 'Watch a <em>drama</em>',
        progress: '1/4',
        button: 'Go',
        action: TimerAction(TimerActionKind.home),
      ),
    ]);
  }

  @override
  Future<RedPacket?> readPacket(String id) async {
    packetReads.add(id);
    return RedPacket(
      id: id,
      style: 1,
      skipDialog: skipPacketDialog,
      title: 'Reward amount',
      claim: 'Claim',
      cancel: 'Later',
    );
  }

  @override
  Future<String?> openPacket(RedPacket packet, Map<String, Object?> ad) async {
    packetOpens.add((packet.id, ad));
    return '1.25 claimed';
  }
}

class _TestVideos extends VideoPlayerPlatform {
  _TestVideos({this.firstError, this.autoInitialize = true});

  final PlatformException? firstError;
  final bool autoInitialize;
  final _events = <StreamController<VideoEvent>>[];
  final played = <int>[];

  void finish(int id) {
    _events[id].add(VideoEvent(eventType: VideoEventType.completed));
  }

  void initializeVideo(int id) {
    _events[id].add(
      VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 10),
        size: const Size(720, 1280),
      ),
    );
  }

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = _events.length;
    final events = StreamController<VideoEvent>();
    _events.add(events);
    if (id == 0 && firstError != null) {
      events.addError(firstError!);
    } else if (autoInitialize) {
      initializeVideo(id);
    }
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => _events[playerId].stream;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();

  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) => _events[playerId].close();

  @override
  Future<void> play(int playerId) async {
    played.add(playerId);
  }

  @override
  Future<void> pause(int playerId) async {}

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async {}

  @override
  Future<Duration> getPosition(int playerId) async => Duration.zero;
}
