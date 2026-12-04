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
    required this.genre,
    required this.continueStory,
    required this.continueEpisode,
    required this.onFilter,
    required this.onStory,
    required this.onSearch,
    required this.onHistory,
    this.footer,
    this.onLoadMore,
  });

  final List<Story> cardItems;
  final List<Story> catalog;
  final String genre;
  final Story? continueStory;
  final int? continueEpisode;
  final ValueChanged<String> onFilter;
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
    final availableGenres = {
      'All',
      for (final story in catalog)
        if (story.genre.isNotEmpty) story.genre,
    };
    final filtered = catalog.where(
      (story) => genre == 'All' || story.genre == genre,
    );
    final content = PageBody(
      storageKey: 'discover',
      maxContentWidth: 850,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(child: Wordmark()),
            const SizedBox(width: 12),
            IconButton(
              tooltip: strings.searchButton,
              onPressed: onSearch,
              icon: const Icon(Icons.search_rounded, size: 22),
              style: IconButton.styleFrom(
                backgroundColor: palette.control,
                foregroundColor: palette.text,
                fixedSize: const Size.square(48),
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        if (cardItems.isNotEmpty) ...[
          const SizedBox(height: 20),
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
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 272),
              child: StoryTile(
                story,
                onTap: () => onStory(story),
                episode: continueEpisode,
              ),
            ),
          ),
        ],
        if (catalog.isNotEmpty) ...[
          SectionTitle(
            strings.discoverFindYourMood,
            caption: strings.discoverMadeForYou,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 10,
              children: [
                for (final option in availableGenres)
                  Semantics(
                    selected: option == genre,
                    child: TextButton(
                      onPressed: () => onFilter(option),
                      style: TextButton.styleFrom(
                        backgroundColor: option == genre
                            ? night
                            : palette.control,
                        foregroundColor: option == genre
                            ? Colors.white
                            : palette.text,
                        minimumSize: const Size(0, 34),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(7),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: Text(
                        option == 'All' ? strings.discoverAllGenres : option,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SectionTitle(
            genre == 'All'
                ? strings.discoverStoriesForYou
                : strings.discoverGenreStories(genre),
            caption: strings.discoverCuratedDaily,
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
                  for (final story in filtered)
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
  const SectionTitle(this.title, {super.key, this.caption, this.onCaption});
  final String title;
  final String? caption;
  final VoidCallback? onCaption;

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
      padding: const EdgeInsets.only(top: 24, bottom: 12),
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
  static const _viewportFraction = .94;
  static const _pageGap = 8.0;

  final _controller = PageController(
    viewportFraction: _viewportFraction,
    keepPage: false,
  );
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stories = widget.stories;
      final paged = stories.length > 1;
      final width = constraints.maxWidth;
      final cardWidth = paged ? width * _viewportFraction - _pageGap : width;
      final wide = cardWidth >= 510;
      final short = MediaQuery.sizeOf(context).height < 720;
      final baseHeight = switch ((wide, short)) {
        (true, true) => 210.0,
        (true, false) => 258.0,
        (false, true) => 224.0,
        (false, false) => 252.0,
      };
      final extraTextHeight = math.max(
        0.0,
        MediaQuery.textScalerOf(context).scale(24) - 24,
      );
      final height = baseHeight + extraTextHeight * 6;
      _Hero card(Story story) =>
          _Hero(story: story, onWatch: () => widget.onStory(story));

      if (!paged) {
        return SizedBox(height: height, child: card(stories.single));
      }

      final palette = Palette(context);
      return Column(
        children: [
          SizedBox(
            height: height,
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemCount: stories.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsetsDirectional.only(end: _pageGap),
                child: card(stories[index]),
              ),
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
                    selected: index == _currentPage,
                    label: '${index + 1} / ${stories.length}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => unawaited(
                        _controller.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      child: SizedBox(
                        width: 26,
                        height: 30,
                        child: Center(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: index == _currentPage ? 18 : 6,
                            height: 5,
                            decoration: BoxDecoration(
                              color: index == _currentPage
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

class _Hero extends StatelessWidget {
  const _Hero({required this.story, required this.onWatch});

  final Story story;
  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 510;
        final inset = wide ? 20.0 : 12.0;
        final posterWidth = math.min(
          (constraints.maxWidth - inset * 2) * .4,
          (constraints.maxHeight - inset * 2) * (2 / 3),
        );
        return Material(
          color: night,
          shape: const RoundedRectangleBorder(
            side: BorderSide(color: Color(0xff354456)),
            borderRadius: BorderRadius.all(Radius.circular(20)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onWatch,
            child: Padding(
              padding: EdgeInsets.all(inset),
              child: Row(
                children: [
                  SizedBox(
                    width: posterWidth,
                    child: AspectRatio(
                      aspectRatio: 2 / 3,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: StoryCover(
                          story.image,
                          placeholderColor: const Color(0xff304052),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: wide ? 24 : 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            story.title,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: heading(
                              wide ? 32 : 24,
                            ).copyWith(color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          strings.discoverShortEpisodeCount(
                            story.genre,
                            story.episodes,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xffd8e2ee),
                          ),
                        ),
                        const SizedBox(height: 14),
                        PrimaryButton(
                          strings.discoverStartWatching,
                          onWatch,
                          icon: Icons.play_arrow_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
          const SizedBox(height: 4),
          Text(
            strings.discoverEpisodeCount(story.genre, story.episodes),
            style: TextStyle(fontSize: 10, color: Palette(context).muted),
          ),
        ],
      ),
    );
  }
}

class StoryTile extends StatelessWidget {
  const StoryTile(this.story, {super.key, required this.onTap, this.episode});
  final Story story;
  final VoidCallback onTap;
  final int? episode;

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
                      strings.discoverEpisodeCount(story.genre, story.episodes),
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

class SearchPage extends StatelessWidget {
  const SearchPage({
    super.key,
    required this.catalog,
    required this.query,
    required this.onSearch,
    required this.onStory,
    required this.onBack,
    this.footer,
  });

  final List<Story> catalog;
  final TextEditingController query;
  final ValueChanged<String> onSearch;
  final ValueChanged<Story> onStory;
  final VoidCallback onBack;
  final Widget? footer;

  static final _whitespace = RegExp(r'\s+');

  @override
  Widget build(BuildContext context) {
    final palette = Palette(context);
    final strings = AppLocalizations.of(context);
    final normalizedQuery = query.text.trim().toLowerCase();
    final exploring = normalizedQuery.isEmpty;
    final terms = exploring
        ? const <String>[]
        : normalizedQuery.split(_whitespace);
    final matches = catalog.where((story) {
      final searchable = '${story.title} ${story.genre}'.toLowerCase();
      return terms.every(searchable.contains);
    }).toList();

    return PageBody(
      storageKey: 'search',
      children: [
        TitleBar(strings.searchTitle, onBack),
        TextField(
          controller: query,
          autofocus: true,
          onChanged: onSearch,
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          autocorrect: false,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: strings.searchTitleOrGenre,
            labelStyle: TextStyle(color: palette.muted),
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            prefixIconColor: palette.muted,
            suffixIcon: query.text.isEmpty
                ? null
                : IconButton(
                    tooltip: strings.searchClear,
                    color: palette.muted,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      query.clear();
                      onSearch('');
                    },
                  ),
          ),
        ),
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
        if (matches.isEmpty && footer == null)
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
                        child: StoryTile(story, onTap: () => onStory(story)),
                      ),
                  ],
                ),
              );
            },
          ),
        ?footer,
      ],
    );
  }
}
