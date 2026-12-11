import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'catalog.dart';
import 'design.dart';
import 'discover.dart';
import 'episode_api.dart';
import 'l10n/app_localizations.dart';
import 'library.dart';
import 'ndp.dart';
import 'player.dart';
import 'profile.dart';
import 'reporting.dart';
import 'rewarded_ads.dart';
import 'rewards_page.dart';
import 'startup_configuration.dart';
import 'story.dart';
import 'timer_action_presenter.dart';
import 'timer_actions_api.dart';

typedef EpisodeUrlLoader = Future<Uri> Function(Story story, int episode);

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final preferences = await SharedPreferences.getInstance();
  final library = Library(
    preferences,
    systemLocale: binding.platformDispatcher.locale,
  );
  final ndp = NdpClient(preferences, selectedLanguage: () => library.language);
  final catalog = CatalogClient(ndp);
  final startupConfiguration = StartupConfiguration.load(ndp);
  final reporting =
      kDebugMode && Platform.environment['SHORTFLICK_DISABLE_REPORTS'] == '1'
      ? null
      : AppReporting(preferences, ndp.report);
  final ads = TopOnRewardedAds(
    startupConfiguration: startupConfiguration,
    onEvent: reporting?.adEvent,
  );
  runApp(
    Storyframe(
      library: library,
      loadHome: (offset) => catalog.home(offset: offset),
      loadFeed: (offset) => catalog.feed(offset: offset),
      searchStories: catalog.search,
      showRewardedAd: ads.show,
      episodeApi: EpisodeApi(ndp),
      timerActionsApi: TimerActionsApi(ndp),
      loadPlaybackUrl: catalog.episodeUrl,
      reporting: reporting,
      startupConfiguration: startupConfiguration,
    ),
  );
}

class Storyframe extends StatefulWidget {
  const Storyframe({
    super.key,
    required this.library,
    required this.loadHome,
    required this.loadFeed,
    this.searchStories,
    required this.showRewardedAd,
    required this.episodeApi,
    this.timerActionsApi,
    this.loadPlaybackUrl,
    this.reporting,
    this.startupConfiguration,
  });

  final Library library;
  final Future<CatalogPage> Function(int offset) loadHome;
  final Future<CatalogPage> Function(int offset) loadFeed;
  final Future<List<Story>> Function(String keyword)? searchStories;
  final ShowRewardedAd showRewardedAd;
  final EpisodeApi episodeApi;
  final TimerActionsApi? timerActionsApi;
  final EpisodeUrlLoader? loadPlaybackUrl;
  final AppReporting? reporting;
  final Future<StartupConfiguration>? startupConfiguration;

  @override
  State<Storyframe> createState() => _StoryframeState();
}

class _StoryframeState extends State<Storyframe> {
  static const _nativeLifecycle = MethodChannel('shortflick/lifecycle');
  _ReportingNavigation? _reportingNavigation;
  TimerActionPresenter? _timerActions;
  final _shellKey = GlobalKey<_ShellState>();
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    final reporting = widget.reporting;
    if (widget.timerActionsApi case final api?) {
      _timerActions = TimerActionPresenter(api, widget.showRewardedAd, () {
        _shellKey.currentState?._switchTab(AppTab.discover);
        _reportingNavigation?.navigator?.popUntil((route) => route.isFirst);
      });
    }
    if (reporting != null || _timerActions != null) {
      _reportingNavigation = _ReportingNavigation(reporting, _pageEntered);
    }
    if (reporting == null) return;
    reporting.start();
    _lifecycle = AppLifecycleListener(
      onStateChange: reporting.lifecycleChanged,
    );
    _nativeLifecycle.setMethodCallHandler((call) async {
      if (call.method == 'terminate') {
        reporting.lifecycleChanged(AppLifecycleState.detached);
        await reporting.settle();
      }
    });
  }

  void _pageEntered(ReportingPage page, bool Function() isCurrent) {
    final actions = _timerActions;
    if (actions == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _reportingNavigation?.navigator?.overlay?.context;
      if (mounted && context != null) {
        unawaited(actions.enter(context, page.timerScene, isCurrent));
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    if (widget.reporting != null) {
      _nativeLifecycle.setMethodCallHandler(null);
      widget.reporting?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.library,
    builder: (context, _) => MaterialApp(
      title: 'ShortFlick',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: widget.library.language.locale,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: widget.library.dark ? ThemeMode.dark : ThemeMode.light,
      themeAnimationDuration: Duration.zero,
      navigatorObservers: [?_reportingNavigation],
      home: _Shell(
        key: _shellKey,
        library: widget.library,
        language: widget.library.language,
        loadHome: widget.loadHome,
        loadFeed: widget.loadFeed,
        searchStories: widget.searchStories,
        showRewardedAd: widget.showRewardedAd,
        episodeApi: widget.episodeApi,
        timerActions: _timerActions,
        loadPlaybackUrl: widget.loadPlaybackUrl,
        reportingNavigation: _reportingNavigation,
        startupConfiguration: widget.startupConfiguration,
      ),
      builder: (context, child) {
        final message = widget.library.message;
        final safeInsets = MediaQuery.viewPaddingOf(context);
        return Stack(
          fit: StackFit.expand,
          children: [
            child!,
            if (message != null)
              Positioned(
                left: 16 + safeInsets.left,
                right: 16 + safeInsets.right,
                bottom: math.max(
                  85,
                  MediaQuery.viewInsetsOf(context).bottom + 16,
                ),
                child: IgnorePointer(
                  child: Center(
                    child: Semantics(
                      liveRegion: true,
                      child: Material(
                        color: night,
                        borderRadius: BorderRadius.circular(24),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Text(
                            message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final line = dark ? const Color(0xff354456) : const Color(0xffdce1de);
    final surface = dark ? const Color(0xff223246) : Colors.white;
    final foreground = dark ? const Color(0xffedf1f2) : ink;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: olive,
      brightness: brightness,
      surface: surface,
      onSurface: foreground,
      primary: dark ? lime : olive,
    );
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: line),
    );
    final theme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: dark ? const Color(0xff152131) : lightBackground,
      bottomSheetTheme: BottomSheetThemeData(
        modalBackgroundColor: surface,
        modalBarrierColor: dark
            ? const Color(0xb3000000)
            : const Color(0xa8111b28),
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: true,
        contentPadding: const EdgeInsets.all(13),
        border: outline,
        enabledBorder: outline,
        focusedBorder: outline.copyWith(
          borderSide: BorderSide(color: colorScheme.primary),
        ),
        hintStyle: TextStyle(
          color: dark ? const Color(0xffa9b6c6) : const Color(0xff64717e),
        ),
      ),
    );
    return theme.copyWith(
      textTheme: theme.textTheme.apply(
        bodyColor: foreground,
        displayColor: foreground,
      ),
    );
  }
}

class _ReportingNavigation extends NavigatorObserver {
  _ReportingNavigation(this.reporting, this.onPage);

  final AppReporting? reporting;
  final void Function(ReportingPage, bool Function()) onPage;
  ReportingPage _rootPage = ReportingPage.home;
  Route<dynamic>? _top;
  (Route<dynamic>, ReportingPage)? _visiblePage;
  int _visit = 0;

  void showRoot(ReportingPage page) {
    _rootPage = page;
    if (_top case final route?
        when route.settings.name == Navigator.defaultRouteName) {
      _enter(route, page);
    }
  }

  @override
  void didChangeTop(Route<dynamic> topRoute, Route<dynamic>? previousTopRoute) {
    _top = topRoute;
    final name = topRoute.settings.name;
    if (name == Navigator.defaultRouteName) {
      _enter(topRoute, _rootPage);
      return;
    }
    for (final page in ReportingPage.values) {
      if (name == page.name) {
        _enter(topRoute, page);
        return;
      }
    }
  }

  void _enter(Route<dynamic> route, ReportingPage page) {
    final entry = (route, page);
    if (_visiblePage == entry) return;
    _visiblePage = entry;
    final visit = ++_visit;
    reporting?.pageEntered(page);
    onPage(page, () => _visit == visit && route.isCurrent);
  }
}

class _CatalogSection {
  _CatalogSection(this.fetch);

  final Future<CatalogPage> Function(int offset) fetch;
  final List<Story> stories = [];
  List<Story> cardItems = const [];
  int offset = 0;
  bool loading = false;
  bool failed = false;
  bool hasMore = false;

  List<Story> get storiesWithCards {
    if (cardItems.isEmpty) return stories;
    final seen = {for (final story in cardItems) story.id};
    return [...cardItems, ...stories.where((story) => seen.add(story.id))];
  }
}

class _Shell extends StatefulWidget {
  const _Shell({
    super.key,
    required this.library,
    required this.language,
    required this.loadHome,
    required this.loadFeed,
    this.searchStories,
    required this.showRewardedAd,
    required this.episodeApi,
    this.timerActions,
    this.loadPlaybackUrl,
    this.reportingNavigation,
    this.startupConfiguration,
  });
  final Library library;
  final AppLanguage language;
  final Future<CatalogPage> Function(int offset) loadHome;
  final Future<CatalogPage> Function(int offset) loadFeed;
  final Future<List<Story>> Function(String keyword)? searchStories;
  final ShowRewardedAd showRewardedAd;
  final EpisodeApi episodeApi;
  final TimerActionPresenter? timerActions;
  final EpisodeUrlLoader? loadPlaybackUrl;
  final _ReportingNavigation? reportingNavigation;
  final Future<StartupConfiguration>? startupConfiguration;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  StartupConfiguration _configuration = StartupConfiguration.defaults;
  AppTab _tab = AppTab.discover;
  bool _usedNavigation = false;
  ProfilePage? _profilePage;
  bool _searching = false;
  final _query = TextEditingController();
  final _homeRevision = ValueNotifier(0);
  late var _home = _CatalogSection(widget.loadHome);
  late var _feed = _CatalogSection(widget.loadFeed);
  int _feedIndex = 0;
  _CatalogSection? _advancingFeed;
  bool _feedCovered = false;

  @override
  void initState() {
    super.initState();
    _observeStartupConfiguration();
    unawaited(_load(_home));
  }

  @override
  void didUpdateWidget(_Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startupConfiguration != widget.startupConfiguration) {
      _observeStartupConfiguration();
    }
    if (oldWidget.language == widget.language) return;
    _home = _CatalogSection(widget.loadHome);
    _feed = _CatalogSection(widget.loadFeed);
    _feedIndex = 0;
    unawaited(_load(_home));
    if (_tab == AppTab.watch) unawaited(_load(_feed));
  }

  void _observeStartupConfiguration() {
    final request = widget.startupConfiguration;
    if (request == null) return;
    unawaited(
      request.then((configuration) {
        if (!mounted || request != widget.startupConfiguration) return;
        setState(() => _configuration = configuration);
        if ((!_usedNavigation || !configuration.tabs.contains(_tab)) &&
            _tab != configuration.initialTab) {
          _switchTab(configuration.initialTab, userInitiated: false);
        }
      }),
    );
  }

  @override
  void dispose() {
    _query.dispose();
    _homeRevision.dispose();
    super.dispose();
  }

  bool _isCurrent(_CatalogSection section) =>
      mounted && (section == _home || section == _feed);

  void _updateCatalog(_CatalogSection section, VoidCallback update) {
    setState(update);
    if (section == _home) {
      scheduleMicrotask(() {
        if (_isCurrent(section)) _homeRevision.value++;
      });
    }
  }

  Future<void> _load(_CatalogSection section) async {
    if (!_isCurrent(section) || section.loading) return;
    _updateCatalog(section, () {
      section.loading = true;
      section.failed = false;
    });
    try {
      final page = await section.fetch(section.offset);
      if (!_isCurrent(section)) return;
      final firstPage = section.stories.isEmpty;
      final existing = section.stories.map((story) => story.id).toSet();
      _updateCatalog(section, () {
        if (section == _home && section.offset == 0) {
          section.cardItems = page.cardItems;
        }
        section.stories.addAll(
          page.stories.where((story) => existing.add(story.id)),
        );
        section.hasMore = page.hasMore && page.nextOffset > section.offset;
        section.offset = page.nextOffset;
        section.loading = false;
      });
      if (section == _feed &&
          firstPage &&
          _tab == AppTab.watch &&
          _feed.stories.isNotEmpty &&
          widget.loadPlaybackUrl != null) {
        widget.library.open(_feed.stories[_feedIndex]);
      }
    } on Exception {
      if (!_isCurrent(section)) return;
      _updateCatalog(section, () {
        section.failed = true;
        section.loading = false;
      });
    }
  }

  void _switchTab(AppTab tab, {bool userInitiated = true}) {
    final enteredFeed = tab == AppTab.watch && _tab != AppTab.watch;
    if (userInitiated) _usedNavigation = true;
    FocusScope.of(context).unfocus();
    setState(() {
      _tab = tab;
      _profilePage = null;
      _searching = false;
    });
    _reportRootPage();
    if (tab == AppTab.watch && _feed.stories.isEmpty && !_feed.failed) {
      unawaited(_load(_feed));
    } else if (enteredFeed &&
        widget.loadPlaybackUrl != null &&
        _feed.stories.isNotEmpty) {
      widget.library.open(_feed.stories[_feedIndex]);
    }
  }

  void _showProfilePage(ProfilePage page) {
    _usedNavigation = true;
    setState(() {
      _profilePage = page;
      _searching = false;
    });
    _reportRootPage();
  }

  void _openSearch() {
    _usedNavigation = true;
    setState(() => _searching = true);
    _reportRootPage();
  }

  void _closePage() {
    FocusScope.of(context).unfocus();
    setState(() {
      _profilePage = null;
      _searching = false;
    });
    _reportRootPage();
  }

  void _reportRootPage() {
    final page = _searching
        ? ReportingPage.search
        : switch (_profilePage) {
            ProfilePage.history => ReportingPage.watchHistory,
            ProfilePage.saved => ReportingPage.myList,
            ProfilePage.plus => ReportingPage.membership,
            ProfilePage.language => ReportingPage.language,
            ProfilePage.feedback => ReportingPage.feedback,
            ProfilePage.about => ReportingPage.about,
            null => switch (_tab) {
              AppTab.discover => ReportingPage.home,
              AppTab.watch => ReportingPage.feed,
              AppTab.rewards => ReportingPage.task,
              AppTab.profile => ReportingPage.settings,
            },
          };
    widget.reportingNavigation?.showRoot(page);
  }

  Future<Story?> _nextStory(_CatalogSection section, Story current) async {
    var stories = section.storiesWithCards;
    if (section.loading || stories.isEmpty) return null;
    final index = stories.indexWhere((story) => story.id == current.id);
    if (index == stories.length - 1 && section.hasMore) {
      final error = AppLocalizations.of(context).catalogMoreFailed;
      await _load(section);
      if (!_isCurrent(section)) return null;
      if (section.failed) {
        widget.library.toast(error);
        return null;
      }
      stories = section.storiesWithCards;
    }
    return stories[(index + 1) % stories.length];
  }

  void _showFeedStory(Story story) {
    final index = _feed.stories.indexWhere((item) => item.id == story.id);
    if (index >= 0) setState(() => _feedIndex = index);
  }

  Future<void> _advanceFeed() async {
    final section = _feed;
    if (_advancingFeed == section || _feedCovered || section.stories.isEmpty) {
      return;
    }
    _advancingFeed = section;
    try {
      final story = await _nextStory(section, section.stories[_feedIndex]);
      if (!_isCurrent(section) ||
          story == null ||
          _tab != AppTab.watch ||
          _feedCovered) {
        return;
      }
      _showFeedStory(story);
      widget.library.open(story);
    } finally {
      if (_advancingFeed == section) _advancingFeed = null;
    }
  }

  void _openPlayer(Story story, {bool fromFeed = false}) {
    if (fromFeed && _feedCovered) return;
    _usedNavigation = true;
    FocusScope.of(context).unfocus();
    widget.library.open(story);
    if (fromFeed) setState(() => _feedCovered = true);
    final navigator = Navigator.of(context);
    final route = navigator.push<void>(
      MaterialPageRoute(
        settings: RouteSettings(name: ReportingPage.playback.name),
        builder: (context) => _DetailPlayback(
          library: widget.library,
          initialStory: story,
          showRewardedAd: widget.showRewardedAd,
          episodeApi: widget.episodeApi,
          loadPlaybackUrl: widget.loadPlaybackUrl,
          findNext: (current) => _nextStory(fromFeed ? _feed : _home, current),
          buildBrowser: (query, onStory, onClose) => ListenableBuilder(
            listenable: _homeRevision,
            builder: (context, _) => _buildSearch(
              query: query,
              onStory: onStory,
              onClose: onClose,
              inPlayback: true,
            ),
          ),
          onChanged: fromFeed ? _showFeedStory : null,
          onBack: navigator.pop,
        ),
      ),
    );
    unawaited(
      route.whenComplete(() {
        if (mounted && fromFeed) setState(() => _feedCovered = false);
      }),
    );
  }

  Widget _buildSearch({
    required TextEditingController query,
    required ValueChanged<Story> onStory,
    required VoidCallback onClose,
    bool inPlayback = false,
  }) => SearchPage(
    catalog: _home.storiesWithCards,
    query: query,
    searchStories: widget.searchStories,
    onStory: onStory,
    onBack: onClose,
    footer: _catalogFooter(
      _home,
      moreLabel: AppLocalizations.of(context).catalogSearchMore,
    ),
    inPlayback: inPlayback,
  );

  Widget? _catalogFooter(_CatalogSection section, {String? moreLabel}) {
    if (section.loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final empty = section.stories.isEmpty && section.cardItems.isEmpty;
    if (!section.failed && !empty && (!section.hasMore || moreLabel == null)) {
      return null;
    }
    final strings = AppLocalizations.of(context);
    final String? message = section.failed
        ? strings.catalogLoadFailed
        : empty
        ? strings.catalogEmpty
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(message, textAlign: TextAlign.center),
            ),
          TextButton(
            onPressed: () => unawaited(_load(section)),
            child: Text(
              section.failed || empty ? strings.catalogRetry : moreLabel!,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = widget.library;
    final strings = AppLocalizations.of(context);
    final showingFeed = _tab == AppTab.watch && _feed.stories.isNotEmpty;
    final overlayStyle = showingFeed || library.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    final selected = _tab;

    final Widget body;
    if (_tab == AppTab.watch) {
      if (!showingFeed) {
        body = Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: _catalogFooter(_feed),
          ),
        );
      } else {
        final story = _feed.stories[_feedIndex];
        body = _Playback(
          library: library,
          story: story,
          showRewardedAd: widget.showRewardedAd,
          episodeApi: widget.episodeApi,
          loadPlaybackUrl: widget.loadPlaybackUrl,
          playbackActive: !_feedCovered,
          onNext: _advanceFeed,
          onOpenDetail: () => _openPlayer(story, fromFeed: true),
        );
      }
    } else if (_profilePage case final page?) {
      body = ProfileDetail(
        page: page,
        library: library,
        onStory: _openPlayer,
        onBack: _closePage,
        reporting: widget.reportingNavigation?.reporting,
      );
    } else if (_searching) {
      body = _buildSearch(
        query: _query,
        onStory: _openPlayer,
        onClose: _closePage,
      );
    } else if (_tab == AppTab.rewards) {
      final actions = widget.timerActions;
      bool isCurrent() =>
          mounted &&
          _tab == AppTab.rewards &&
          ModalRoute.of(context)?.isCurrent == true;
      body = actions == null
          ? const SizedBox.shrink()
          : RewardsPage(
              key: ValueKey(widget.language),
              load: actions.api.tasks,
              onBalance: () => actions.withdraw(context, isCurrent),
              onTask: (action) => actions.run(context, action, isCurrent),
            );
    } else if (_tab == AppTab.profile) {
      body = Profile(library: library, onPage: _showProfilePage);
    } else {
      final recent = library.mostRecent;
      body = DiscoverPage(
        catalog: _home.stories,
        cardItems: _home.cardItems,
        continueStory: recent,
        continueEpisode: recent == null ? null : library.episodeFor(recent.id),
        onStory: _openPlayer,
        onSearch: _openSearch,
        onHistory: () => _showProfilePage(ProfilePage.history),
        footer: _catalogFooter(_home, moreLabel: strings.catalogLoadMore),
        onLoadMore: _home.hasMore && !_home.loading && !_home.failed
            ? () => unawaited(_load(_home))
            : null,
      );
    }

    final nested = _profilePage != null || _searching;
    final hideNavigation = _searching || _profilePage == ProfilePage.history;
    final media = MediaQuery.of(context);
    final insets = media.viewPadding;
    final sideNavigation =
        !hideNavigation &&
        Theme.of(context).platform == TargetPlatform.iOS &&
        media.size.width > media.size.height &&
        media.size.width - insets.horizontal >= 640 &&
        media.viewInsets.bottom == 0;
    final edge = !sideNavigation
        ? _NavigationEdge.bottom
        : insets.left > insets.right
        ? _NavigationEdge.left
        : _NavigationEdge.right;
    final navigation = _NavigationBar(
      tabs: _configuration.tabs,
      selected: selected,
      onSelect: _switchTab,
      edge: edge,
      background: _configuration.navigationBackground,
    );
    final content = showingFeed
        ? body
        : SafeArea(bottom: hideNavigation, child: body);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: PopScope(
        canPop: !nested && _tab == _configuration.initialTab,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (nested) {
            _closePage();
          } else if (_tab != _configuration.initialTab) {
            _switchTab(_configuration.initialTab);
          }
        },
        child: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (edge == _NavigationEdge.left) navigation,
              Expanded(
                key: const ValueKey('shell-content'),
                child: Builder(
                  builder: (context) => MediaQuery.removeViewPadding(
                    context: context,
                    removeLeft: edge == _NavigationEdge.left,
                    removeRight: edge == _NavigationEdge.right,
                    child: content,
                  ),
                ),
              ),
              if (edge == _NavigationEdge.right) navigation,
            ],
          ),
          bottomNavigationBar: hideNavigation || sideNavigation
              ? null
              : navigation,
        ),
      ),
    );
  }
}

enum _NavigationEdge { bottom, left, right }

class _NavigationBar extends StatelessWidget {
  const _NavigationBar({
    required this.tabs,
    required this.selected,
    required this.onSelect,
    required this.edge,
    this.background,
  });

  final List<AppTab> tabs;
  final AppTab selected;
  final ValueChanged<AppTab> onSelect;
  final _NavigationEdge edge;
  final Color? background;

  Color _selectedForeground(Color surface, Palette palette) {
    final accent = palette.dark ? lime : const Color(0xff61712f);
    final backgroundLuminance = surface.computeLuminance() + .05;
    final accentLuminance = accent.computeLuminance() + .05;
    final contrast =
        math.max(backgroundLuminance, accentLuminance) /
        math.min(backgroundLuminance, accentLuminance);
    if (contrast >= 4.5) return accent;

    final whiteContrast = 1.05 / backgroundLuminance;
    final blackContrast = backgroundLuminance / .05;
    return whiteContrast >= blackContrast ? Colors.white : Colors.black;
  }

  @override
  Widget build(BuildContext context) {
    final color = background ?? (Palette(context).dark ? night : Colors.white);
    final palette = Palette.forBrightness(
      ThemeData.estimateBrightnessForColor(color),
    );
    final activeColor = _selectedForeground(color, palette);
    final strings = AppLocalizations.of(context);
    final side = edge != _NavigationEdge.bottom;
    final itemHeight = math.max(
      54.0,
      MediaQuery.textScalerOf(context).scale(10) + 40,
    );
    final railWidth = math.max(
      76.0,
      MediaQuery.textScalerOf(context).scale(10) * 6,
    );
    final destinations = tabs.map(
      (tab) => switch (tab) {
        AppTab.discover => (
          tab,
          Icons.home_outlined,
          strings.navigationDiscover,
        ),
        AppTab.watch => (
          tab,
          Icons.play_circle_outline_rounded,
          strings.navigationRecommend,
        ),
        AppTab.rewards => (
          tab,
          Icons.redeem_outlined,
          strings.navigationRewards,
        ),
        AppTab.profile => (
          tab,
          Icons.account_circle_outlined,
          strings.navigationProfile,
        ),
      },
    );
    final buttons = destinations.map((destination) {
      final (tab, icon, label) = destination;
      final active = selected == tab;
      final foreground = active ? activeColor : palette.muted;
      return Semantics(
        button: true,
        selected: active,
        child: InkWell(
          onTap: () => onSelect(tab),
          child: SizedBox(
            height: itemHeight,
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 21, color: foreground),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }).toList();
    final border = BorderSide(color: palette.line);
    return Material(
      color: color,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: switch (edge) {
            _NavigationEdge.bottom => Border(top: border),
            _NavigationEdge.left => Border(right: border),
            _NavigationEdge.right => Border(left: border),
          },
        ),
        child: SafeArea(
          top: side,
          left: edge != _NavigationEdge.right,
          right: edge != _NavigationEdge.left,
          minimum: side ? EdgeInsets.zero : const EdgeInsets.only(bottom: 8),
          child: side
              ? SizedBox(
                  width: railWidth,
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(children: buttons),
                    ),
                  ),
                )
              : Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Row(
                      children: [
                        for (final button in buttons) Expanded(child: button),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _DetailPlayback extends StatefulWidget {
  const _DetailPlayback({
    required this.library,
    required this.initialStory,
    required this.showRewardedAd,
    required this.episodeApi,
    this.loadPlaybackUrl,
    required this.findNext,
    required this.buildBrowser,
    required this.onBack,
    this.onChanged,
  });

  final Library library;
  final Story initialStory;
  final ShowRewardedAd showRewardedAd;
  final EpisodeApi episodeApi;
  final EpisodeUrlLoader? loadPlaybackUrl;
  final Future<Story?> Function(Story) findNext;
  final Widget Function(
    TextEditingController query,
    ValueChanged<Story> onStory,
    VoidCallback onClose,
  )
  buildBrowser;
  final VoidCallback onBack;
  final ValueChanged<Story>? onChanged;

  @override
  State<_DetailPlayback> createState() => _DetailPlaybackState();
}

class _DetailPlaybackState extends State<_DetailPlayback> {
  late Story _story = widget.initialStory;
  final _browseQuery = TextEditingController();
  bool _browsing = false;
  bool _advancing = false;

  @override
  void dispose() {
    _browseQuery.dispose();
    super.dispose();
  }

  void _closeBrowser() {
    FocusScope.of(context).unfocus();
    setState(() => _browsing = false);
  }

  void _changeStory(Story story) {
    setState(() => _story = story);
    widget.onChanged?.call(story);
    widget.library.open(story);
  }

  void _pickStory(Story story) {
    _closeBrowser();
    if (story.id != _story.id) _changeStory(story);
  }

  Future<void> _next() async {
    if (_advancing) return;
    _advancing = true;
    final story = _story;
    final episode = widget.library.episodeFor(story.id);
    try {
      final next = await widget.findNext(story);
      if (!mounted ||
          next == null ||
          _story.id != story.id ||
          _browsing ||
          widget.library.episodeFor(story.id) != episode ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      _changeStory(next);
    } finally {
      _advancing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final sideBySide =
        _browsing && MediaQuery.orientationOf(context) == Orientation.landscape;
    return PopScope<void>(
      canPop: !_browsing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _browsing) _closeBrowser();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: night,
          body: SafeArea(
            left: sideBySide,
            top: sideBySide,
            right: sideBySide,
            bottom: sideBySide,
            child: Flex(
              direction: sideBySide ? Axis.horizontal : Axis.vertical,
              children: [
                Expanded(
                  flex: sideBySide ? 1 : 2,
                  child: _Playback(
                    library: widget.library,
                    story: _story,
                    showRewardedAd: widget.showRewardedAd,
                    episodeApi: widget.episodeApi,
                    loadPlaybackUrl: widget.loadPlaybackUrl,
                    onNext: _next,
                    onBack: widget.onBack,
                    onBrowse: () => setState(() => _browsing = true),
                    browsing: _browsing,
                  ),
                ),
                if (_browsing)
                  Expanded(
                    flex: sideBySide ? 1 : 3,
                    child: SafeArea(
                      top: false,
                      bottom: false,
                      child: ColoredBox(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: SafeArea(
                          left: false,
                          top: false,
                          right: false,
                          child: widget.buildBrowser(
                            _browseQuery,
                            _pickStory,
                            _closeBrowser,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Playback extends StatelessWidget {
  const _Playback({
    required this.library,
    required this.story,
    required this.showRewardedAd,
    required this.episodeApi,
    this.loadPlaybackUrl,
    required this.onNext,
    this.playbackActive = true,
    this.onBack,
    this.onOpenDetail,
    this.onBrowse,
    this.browsing = false,
  });

  final Library library;
  final Story story;
  final ShowRewardedAd showRewardedAd;
  final EpisodeApi episodeApi;
  final EpisodeUrlLoader? loadPlaybackUrl;
  final bool playbackActive;
  final VoidCallback onNext;
  final VoidCallback? onBack;
  final VoidCallback? onOpenDetail;
  final VoidCallback? onBrowse;
  final bool browsing;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: library,
    builder: (context, _) => StoryPlayer(
      key: onBack == null ? null : ValueKey(story.id),
      story: story,
      episode: onBack == null
          ? library.previewEpisodeFor(story.id)
          : library.episodeFor(story.id),
      saved: library.saved.contains(story.id),
      playing: library.playing,
      showRewardedAd: showRewardedAd,
      episodeApi: episodeApi,
      loadPlaybackUrl: loadPlaybackUrl,
      playbackActive: playbackActive,
      onToggleSaved: () => library.toggleSaved(story),
      onNext: onNext,
      onOpenDetail: onOpenDetail ?? () {},
      onUnlock: (episode, count, announce) => library.unlockEpisode(
        story,
        episode,
        count: count,
        announce: announce,
      ),
      onTogglePlayback: () => library.togglePlayback(story),
      onBack: onBack,
      onBrowse: onBrowse,
      browsing: browsing,
    ),
  );
}
