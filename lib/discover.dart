import 'dart:async';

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
    final featured = catalog.isEmpty ? null : catalog.first;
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
            TextButton.icon(
              onPressed: onSearch,
              style: TextButton.styleFrom(
                backgroundColor: palette.control,
                foregroundColor: palette.text,
                minimumSize: const Size(0, 44),
              ),
              icon: const Icon(Icons.search_rounded, size: 18),
              label: Text(strings.searchButton),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (featured != null)
          _Hero(story: featured, onWatch: () => onStory(featured)),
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
                        featured: story.id == featured?.id,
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

class _Hero extends StatelessWidget {
  const _Hero({required this.story, required this.onWatch});
  final Story story;
  final VoidCallback onWatch;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final strings = AppLocalizations.of(context);
      final width = constraints.maxWidth;
      final wide = width >= 510;
      final short = MediaQuery.sizeOf(context).height < 720;
      final minHeight = switch ((wide, short)) {
        (true, true) => 210.0,
        (true, false) => 260.0,
        (false, true) => 244.0,
        (false, false) => 292.0,
      };
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: night,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: width, minHeight: minHeight),
            child: Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Positioned.fill(
                  left: wide ? width * .42 : 0,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StoryCover(
                        story.image,
                        placeholderColor: night,
                        alignment: wide
                            ? const Alignment(0, -.5)
                            : Alignment.center,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: wide
                              ? const LinearGradient(
                                  colors: [night, Color(0x001b2939)],
                                  stops: [0, .46],
                                )
                              : const LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Color(0xec101b2d),
                                    Color(0x00101b2d),
                                  ],
                                  stops: [0, .8],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(wide ? 22 : 18),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wide ? width * .43 : 310,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Badge(strings.discoverEditorsPick, featured: true),
                        const SizedBox(height: 9),
                        Text(
                          story.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: heading(29).copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          strings.discoverShortEpisodeCount(
                            story.genre,
                            story.episodes,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xffe9ebed),
                          ),
                        ),
                        const SizedBox(height: 13),
                        PrimaryButton(
                          strings.discoverStartWatching,
                          onWatch,
                          white: true,
                          icon: Icons.play_arrow_rounded,
                        ),
                      ],
                    ),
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

class _Badge extends StatelessWidget {
  const _Badge(this.label, {this.featured = false});
  final String label;
  final bool featured;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: featured ? lime : Colors.white,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Text(
        label,
        style: TextStyle(
          color: ink,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: featured ? .75 : 0,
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
