import 'dart:async';
import 'dart:math' as math;

// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import 'design.dart';
import 'l10n/app_localizations.dart';
import 'story.dart';

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({
    super.key,
    required this.cardItems,
    required this.catalog,
    required this.continueStory,
    required this.continueEpisode,
    required this.onStory,
    required this.onSearch,
    required this.onHistory,
    this.footer,
    this.onLoadMore,
  });

  final List<Story> cardItems;
  final List<Story> catalog;
  final Story? continueStory;
  final int? continueEpisode;
  final ValueChanged<Story> onStory;
  final VoidCallback onSearch;
  final VoidCallback onHistory;
  final Widget? footer;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    final strings = AppLocalizations.of(context);
    final featuredIds = cardItems.map((story) => story.id).toSet();
    final content = PageBody(
      storageKey: 'discover',
      maxContentWidth: PageHeader.maxContentWidth,
      topPadding: PageHeader.topPadding,
      children: [
        PageHeader(
          title: const Wordmark(),
          trailing: IconButton(
            tooltip: strings.searchButton,
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: palette.control,
              foregroundColor: palette.text,
              fixedSize: const Size.square(PageHeader.minHeight),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
        if (cardItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          _FeaturedCarousel(
            key: ValueKey((
              cardItems.length,
              cardItems.first.id,
              cardItems.last.id,
            )),
            stories: cardItems,
            onStory: onStory,
          ),
        ],
        if (continueStory case final story?) ...[
          SectionTitle(
            strings.discoverContinueWatching,
            caption: strings.discoverViewAll,
            onCaption: onHistory,
            topPadding: cardItems.isEmpty ? 24 : 12,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 272),
              child: StoryTile(
                story,
                onTap: () => onStory(story),
                episode: continueEpisode,
                showGenre: false,
              ),
            ),
          ),
        ],
        if (catalog.isNotEmpty) ...[
          SectionTitle(
            strings.discoverStoriesForYou,
            caption: strings.discoverCuratedDaily,
            topPadding: cardItems.isNotEmpty && continueStory == null ? 12 : 24,
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 10.0;
              final width = constraints.maxWidth;
              final minCardWidth =
                  MediaQuery.textScalerOf(context).scale(12) / 12 * 94;
              final fittingColumns =
                  ((width + spacing) / (minCardWidth + spacing)).floor();
              final columns = switch ((width, fittingColumns)) {
                (>= 744, >= 6) => 6,
                (>= 510, >= 4) => 4,
                (< 510, >= 3) => 3,
                (_, >= 2) => 2,
                _ => 1,
              };
              final cardWidth = (width - spacing * (columns - 1)) / columns;
              return Wrap(
                spacing: spacing,
                runSpacing: 18,
                children: [
                  for (final story in catalog)
                    SizedBox(
                      width: cardWidth,
                      child: _StoryCard(
                        story,
                        () => onStory(story),
                        featured: featuredIds.contains(story.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        if (footer != null)
          Padding(padding: const EdgeInsets.only(top: 16), child: footer),
      ],
    );
    return _DiscoverScrollLoader(onLoadMore: onLoadMore, child: content);
  }
}

class _DiscoverScrollLoader extends StatefulWidget {
  const _DiscoverScrollLoader({required this.onLoadMore, required this.child});

  final VoidCallback? onLoadMore;
  final Widget child;

  @override
  State<_DiscoverScrollLoader> createState() => _DiscoverScrollLoaderState();
}

class _DiscoverScrollLoaderState extends State<_DiscoverScrollLoader> {
  static const _loadMoreDistance = 320.0;

  bool _userScrolling = false;
  bool _dragTowardsEnd = false;
  bool _requestedPage = false;

  bool _handleScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    final towardsEnd = switch (notification) {
      ScrollUpdateNotification(:final scrollDelta) => (scrollDelta ?? 0) > 0,
      OverscrollNotification(:final overscroll) => overscroll > 0,
      _ => false,
    };
    switch (notification) {
      case ScrollStartNotification(:final dragDetails):
        _userScrolling = dragDetails != null;
        _dragTowardsEnd = false;
        _requestedPage = false;
      case UserScrollNotification(:final direction):
        _dragTowardsEnd = direction == ScrollDirection.reverse;
      case ScrollEndNotification():
        _userScrolling = false;
    }
    if (_userScrolling &&
        _dragTowardsEnd &&
        !_requestedPage &&
        widget.onLoadMore != null &&
        towardsEnd &&
        notification.metrics.extentAfter <= _loadMoreDistance) {
      _requestedPage = true;
      scheduleMicrotask(() {
        if (mounted) widget.onLoadMore?.call();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _handleScroll,
        child: widget.child,
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.caption,
    this.onCaption,
    this.topPadding = 24,
  });
  final String title;
  final String? caption;
  final VoidCallback? onCaption;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      caption ?? '',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: Palette(context).muted,
      ),
    );
    return Padding(
      padding: EdgeInsets.only(top: topPadding, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: Text(title, style: heading(20))),
          if (caption != null)
            onCaption == null
                ? label
                : InkWell(
                    onTap: onCaption,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8, top: 7),
                      child: label,
                    ),
                  ),
        ],
      ),
    );
  }
}

class _FeaturedCarousel extends StatefulWidget {
  const _FeaturedCarousel({
    super.key,
    required this.stories,
    required this.onStory,
  });

  final List<Story> stories;
  final ValueChanged<Story> onStory;

  @override
  State<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<_FeaturedCarousel> {
  static const _maxPageFraction = .65;
  static const _posterAspectRatio = 3 / 4;
  static const _pageGap = 8.0;

  // Start inside the repeating sequence so the first poster shows both neighbors.
  late int _currentPage = widget.stories.length * 1000;
  PageController? _controller;

  PageController _controllerFor(double viewportFraction) {
    final previous = _controller;
    if (previous?.viewportFraction == viewportFraction) return previous!;
    final controller = PageController(
      initialPage: _currentPage,
      viewportFraction: viewportFraction,
      keepPage: false,
    );
    _controller = controller;
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
    return controller;
  }

  void _selectPage(PageController controller, int page) {
    unawaited(
      controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stories = widget.stories;
      final heightLimit = math.min(
        MediaQuery.sizeOf(context).height / 3,
        212.0,
      );
      final width = constraints.maxWidth;
      final posterWidth = math.min(
        width * _maxPageFraction - _pageGap,
        heightLimit * _posterAspectRatio,
      );
      final height = posterWidth / _posterAspectRatio;

      if (stories.length == 1) {
        final story = stories.single;
        return Center(
          child: SizedBox(
            width: posterWidth,
            height: height,
            child: _FeaturedPoster(
              story: story,
              selected: true,
              onTap: () => widget.onStory(story),
            ),
          ),
        );
      }

      final controller = _controllerFor((posterWidth + _pageGap) / width);
      final palette = Palette(context);
      final selected = _currentPage % stories.length;
      return Column(
        children: [
          SizedBox(
            width: width,
            height: height,
            child: PageView.builder(
              key: ObjectKey(controller),
              controller: controller,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final story = stories[index % stories.length];
                final isCurrent = index == _currentPage;
                return AnimatedBuilder(
                  animation: controller,
                  builder: (context, child) {
                    final page = controller.hasClients
                        ? controller.page ?? _currentPage.toDouble()
                        : _currentPage.toDouble();
                    final distance = (index - page).clamp(-1.0, 1.0);
                    return Transform.translate(
                      offset: Offset(-distance * posterWidth * .045, 0),
                      child: Transform.scale(
                        scale: 1 - distance.abs() * .15,
                        child: child,
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _pageGap / 2,
                    ),
                    child: _FeaturedPoster(
                      story: story,
                      selected: isCurrent,
                      onTap: () => isCurrent
                          ? widget.onStory(story)
                          : _selectPage(controller, index),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                for (var index = 0; index < stories.length; index++)
                  Semantics(
                    button: true,
                    selected: index == selected,
                    label: '${index + 1} / ${stories.length}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        final forward = (index - selected) % stories.length;
                        final distance = forward > stories.length ~/ 2
                            ? forward - stories.length
                            : forward;
                        _selectPage(controller, _currentPage + distance);
                      },
                      child: SizedBox(
                        width: 26,
                        height: 30,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: index == selected ? 18 : 6,
                            height: 5,
                            decoration: BoxDecoration(
                              color: index == selected
                                  ? palette.accent
                                  : palette.muted.withValues(alpha: .42),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _FeaturedPoster extends StatelessWidget {
  const _FeaturedPoster({
    required this.story,
    required this.selected,
    required this.onTap,
  });

  final Story story;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: selected
          ? '${strings.discoverStartWatching}, ${story.title}'
          : story.title,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: night,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            StoryCover(
              story.image,
              placeholder: Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    story.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: heading(22).copyWith(color: Colors.white),
                  ),
                ),
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.all(Radius.circular(4)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Text(
        label,
        style: const TextStyle(
          color: ink,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    ),
  );
}

class _StoryCard extends StatelessWidget {
  const _StoryCard(this.story, this.onTap, {required this.featured});
  final Story story;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 119 / 157,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StoryCover(story.image),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Color(0x66162231), Color(0x00162231)],
                        stops: [0, .55],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: _Badge(
                      featured
                          ? strings.discoverTopPick
                          : strings.discoverEpisodeBadge(story.episodes),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            story.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          if (featured) ...[
            const SizedBox(height: 4),
            Text(
              strings.discoverEpisodeTotal(story.episodes),
              style: TextStyle(fontSize: 10, color: Palette(context).muted),
            ),
          ],
        ],
      ),
    );
  }
}

class StoryTile extends StatelessWidget {
  const StoryTile(
    this.story, {
    super.key,
    required this.onTap,
    this.episode,
    this.showGenre = true,
  });
  final Story story;
  final VoidCallback onTap;
  final int? episode;
  final bool showGenre;

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    final strings = AppLocalizations.of(context);
    final meta = TextStyle(color: palette.muted, fontSize: 11);
    final currentEpisode = episode;
    final progress = currentEpisode == null
        ? strings.discoverTapToWatch
        : strings.discoverResumeEpisode(currentEpisode);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: BorderSide(color: palette.line),
    );
    return Material(
      color: palette.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 12,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: StoryCover(story.image, width: 67, height: 86),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      showGenre
                          ? strings.discoverEpisodeCount(
                              story.genre,
                              story.episodes,
                            )
                          : strings.discoverEpisodeTotal(story.episodes),
                      style: meta,
                    ),
                    const SizedBox(height: 7),
                    Text(progress, style: meta),
                  ],
                ),
              ),
              Icon(Icons.play_arrow_rounded, size: 16, color: palette.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.catalog,
    required this.query,
    required this.onStory,
    required this.onBack,
    this.searchStories,
    this.footer,
    this.inPlayback = false,
  });

  final List<Story> catalog;
  final TextEditingController query;
  final ValueChanged<Story> onStory;
  final VoidCallback onBack;
  final Future<List<Story>> Function(String keyword)? searchStories;
  final Widget? footer;
  final bool inPlayback;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  static const _searchDelay = Duration(milliseconds: 300);
  static final _whitespace = RegExp(r'\s+');
  static final _turkishI = RegExp('[İı]');

  late String _input = widget.query.text;
  Locale? _locale;
  Timer? _debounce;
  List<Story> _results = const [];
  int _searchRequest = 0;
  bool _loading = false;
  bool _failed = false;

  String get _keyword => _input.trim();
  bool get _remoteSearch => _keyword.isNotEmpty && widget.searchStories != null;

  @override
  void initState() {
    super.initState();
    widget.query.addListener(_inputChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    if (_locale == locale) return;
    _locale = locale;
    _scheduleSearch();
  }

  @override
  void didUpdateWidget(SearchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      oldWidget.query.removeListener(_inputChanged);
      widget.query.addListener(_inputChanged);
      _input = widget.query.text;
      _scheduleSearch();
    } else if (oldWidget.searchStories != widget.searchStories) {
      _scheduleSearch();
    }
  }

  @override
  void dispose() {
    widget.query.removeListener(_inputChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void _inputChanged() {
    final input = widget.query.text;
    if (input == _input) return;
    final previous = _keyword;
    setState(() {
      _input = input;
      if (_keyword != previous) _scheduleSearch();
    });
  }

  void _scheduleSearch() {
    _debounce?.cancel();
    _searchRequest++;
    _results = const [];
    _loading = _remoteSearch;
    _failed = false;
    if (_loading) _debounce = Timer(_searchDelay, () => unawaited(_request()));
  }

  Future<void> _request() async {
    _debounce?.cancel();
    final search = widget.searchStories;
    final keyword = _keyword;
    if (search == null || keyword.isEmpty) return;
    final request = ++_searchRequest;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final results = await search(keyword);
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _searchRequest) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  List<Story> _localMatches() {
    if (_keyword.isEmpty) return widget.catalog;
    final turkish = _locale?.languageCode == 'tr';
    String normalize(String value) =>
        (turkish ? value.replaceAll(_turkishI, 'i') : value).toLowerCase();
    final terms = normalize(_keyword).split(_whitespace);
    return widget.catalog.where((story) {
      final searchable = normalize('${story.title} ${story.genre}');
      return terms.every(searchable.contains);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (!_remoteSearch) return _buildResults(context, _localMatches());
    final matches = !_loading && !_failed && _results.isEmpty
        ? _localMatches()
        : _results;
    return _buildResults(context, matches, loading: _loading, failed: _failed);
  }

  Widget _buildResults(
    BuildContext context,
    List<Story> matches, {
    bool loading = false,
    bool failed = false,
  }) {
    final palette = Palette(context);
    final strings = AppLocalizations.of(context);
    final exploring = _keyword.isEmpty;
    final footer = _remoteSearch ? null : widget.footer;
    final inPlayback = widget.inPlayback;

    final results = PageBody(
      storageKey: inPlayback ? 'playbackBrowse' : 'search',
      topPadding: inPlayback ? 6 : 14,
      children: [
        if (!inPlayback) TitleBar(strings.searchTitle, widget.onBack),
        TextField(
          controller: widget.query,
          autofocus: !inPlayback,
          onSubmitted: (_) {
            if (_debounce?.isActive == true) unawaited(_request());
            FocusScope.of(context).unfocus();
          },
          autocorrect: false,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: strings.searchTitleOrGenre,
            labelStyle: TextStyle(color: palette.muted),
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            prefixIconColor: palette.muted,
            suffixIcon: _input.isEmpty
                ? null
                : IconButton(
                    tooltip: strings.searchClear,
                    color: palette.muted,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: widget.query.clear,
                  ),
          ),
        ),
        if (inPlayback && exploring)
          const SizedBox(height: 10)
        else
          Semantics(
            header: true,
            liveRegion: !exploring && matches.isNotEmpty,
            value: exploring || matches.isEmpty
                ? null
                : strings.searchResultCount(matches.length),
            child: SectionTitle(
              exploring ? strings.searchExplore : strings.searchResults,
            ),
          ),
        if (loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: strings.searchResults,
              ),
            ),
          )
        else if (failed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(strings.catalogLoadFailed, textAlign: TextAlign.center),
                TextButton(
                  onPressed: _request,
                  child: Text(strings.catalogRetry),
                ),
              ],
            ),
          )
        else if (matches.isEmpty && footer == null)
          Semantics(
            liveRegion: true,
            child: Text(
              strings.searchNoResults,
              style: TextStyle(fontSize: 13, color: palette.muted),
            ),
          ),
        if (matches.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final width = constraints.maxWidth;
              final tileMinWidth =
                  MediaQuery.textScalerOf(context).scale(13) / 13 * 250;
              final twoColumns = width >= tileMinWidth * 2 + spacing;
              return Padding(
                padding: const EdgeInsets.only(bottom: spacing),
                child: Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final story in matches)
                      SizedBox(
                        width: twoColumns ? (width - spacing) / 2 : width,
                        child: StoryTile(
                          story,
                          onTap: () => widget.onStory(story),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ?footer,
      ],
    );
    if (!inPlayback) return results;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(19, 8, 19, 0),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(strings.playerBrowse, style: heading(21)),
                ),
              ),
              RoundButton(
                Icons.close_rounded,
                strings.playerClose,
                widget.onBack,
              ),
            ],
          ),
        ),
        Expanded(child: results),
      ],
    );
  }
}
