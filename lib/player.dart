import 'dart:async';
import 'dart:math' as math;

// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'design.dart';
import 'episode_video.dart';
import 'l10n/app_localizations.dart';
import 'rewarded_ads.dart';
import 'story.dart';

const _playerBackground = Color(0xFF111C2B);
const _selectBackground = Color(0xFF1C2938);
const _playerColumnWidth = 520.0;
const _headerControlSize = 44.0;
const _playbackControlSize = 55.0;
const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
);

String _episodeNumber(int episode) => episode.toString().padLeft(2, '0');

class StoryPlayer extends StatefulWidget {
  const StoryPlayer({
    super.key,
    required this.story,
    required this.episode,
    required this.playing,
    required this.saved,
    required this.unlocked,
    required this.onToggleSaved,
    required this.onNext,
    required this.onEpisode,
    required this.onUnlock,
    required this.showRewardedAd,
    required this.onOpenDetail,
    required this.onTogglePlayback,
    this.loadPlaybackUrl,
    this.playbackActive = true,
    this.onBack,
  });

  final Story story;
  final int episode;
  final bool playing;
  final bool saved;
  final Set<int> unlocked;
  final VoidCallback onToggleSaved;
  final VoidCallback onNext;
  final ValueChanged<int> onEpisode;
  final ValueChanged<int> onUnlock;
  final ShowRewardedAd showRewardedAd;
  final VoidCallback onOpenDetail;
  final VoidCallback onTogglePlayback;
  final Future<Uri> Function(Story, int)? loadPlaybackUrl;
  final bool playbackActive;
  final VoidCallback? onBack;

  @override
  State<StoryPlayer> createState() => _StoryPlayerState();
}

class _StoryPlayerState extends State<StoryPlayer> {
  late final _video = EpisodeVideo(onCompleted: _onVideoCompleted);
  bool _showingEpisodes = false;
  double _dragStart = 0;
  double _dragEnd = 0;

  static bool _canLoadVideo(StoryPlayer player) =>
      player.loadPlaybackUrl != null &&
      player.episode >= 1 &&
      player.episode <= player.story.episodes &&
      (player.episode < firstAdEpisode ||
          player.unlocked.contains(player.episode));

  @override
  void initState() {
    super.initState();
    _video.addListener(_rebuildVideo);
    _video.setCovered(!widget.playbackActive);
    _loadEpisode();
  }

  @override
  void didUpdateWidget(StoryPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_canLoadVideo(oldWidget) != _canLoadVideo(widget) ||
        oldWidget.story.id != widget.story.id ||
        oldWidget.episode != widget.episode) {
      _video.setCovered(
        _showingEpisodes || !widget.playbackActive,
        resume: false,
      );
      _loadEpisode();
    } else if (oldWidget.playbackActive != widget.playbackActive) {
      _video.setCovered(_showingEpisodes || !widget.playbackActive);
    }
  }

  void _rebuildVideo() => setState(() {});

  void _onVideoCompleted() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (widget.onBack != null ||
        !widget.playbackActive ||
        _showingEpisodes ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    widget.onNext();
  }

  void _loadEpisode() {
    if (!_canLoadVideo(widget)) {
      _video.clear();
      return;
    }
    final story = widget.story;
    final episode = widget.episode;
    final load = widget.loadPlaybackUrl!;
    unawaited(_video.load(() => load(story, episode)));
  }

  @override
  void dispose() {
    _video.removeListener(_rebuildVideo);
    _video.dispose();
    super.dispose();
  }

  Future<void> _episodeAction() async {
    if (widget.onBack == null) {
      widget.onOpenDetail();
      return;
    }
    if (_showingEpisodes) return;
    _showingEpisodes = true;
    _video.setCovered(true);
    final story = widget.story;
    final currentEpisode = widget.episode;
    final unlockedEpisodes = Set<int>.unmodifiable(widget.unlocked);
    final showRewardedAd = widget.showRewardedAd;
    var resume = true;
    try {
      final selection = await showModalBottomSheet<(int, bool)>(
        context: context,
        routeSettings: const RouteSettings(name: 'episodePicker'),
        isScrollControlled: true,
        useSafeArea: true,
        shape: _sheetShape,
        constraints: const BoxConstraints(maxWidth: _playerColumnWidth),
        builder: (context) => LayoutBuilder(
          builder: (context, constraints) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .75),
            child: _EpisodeSheet(
              story: story,
              episode: currentEpisode,
              unlocked: unlockedEpisodes,
              showRewardedAd: showRewardedAd,
            ),
          ),
        ),
      );
      if (!mounted || selection == null || widget.story.id != story.id) return;
      final (episode, unlocked) = selection;
      resume = episode == widget.episode;
      if (unlocked) {
        widget.onUnlock(episode);
      } else {
        widget.onEpisode(episode);
      }
    } finally {
      _showingEpisodes = false;
      if (mounted) _video.setCovered(!widget.playbackActive, resume: resume);
    }
  }

  Widget _buildPlaybackControl(
    VideoPlayerController? controller,
    bool real,
    double buttonTop,
    AppLocalizations strings,
  ) {
    Widget placeAtCenter(Widget child) => Padding(
      padding: EdgeInsets.only(top: buttonTop),
      child: Align(alignment: Alignment.topCenter, child: child),
    );

    if (!real) {
      return placeAtCenter(
        _RoundControl(
          label: widget.playing
              ? strings.playerPausePreview
              : strings.playerPlayPreview,
          icon: widget.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
          onPressed: widget.onTogglePlayback,
          isPlayback: true,
        ),
      );
    }
    if (controller != null) {
      return ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: controller,
        builder: (context, value, child) => value.isPlaying
            ? Semantics(
                button: true,
                label: strings.playerPause,
                onTap: _video.toggle,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: _video.toggle,
                  child: const SizedBox.expand(),
                ),
              )
            : placeAtCenter(
                _RoundControl(
                  label: strings.playerPlay,
                  icon: Icons.play_arrow_rounded,
                  onPressed: _video.toggle,
                  isPlayback: true,
                ),
              ),
      );
    }
    if (_video.status == EpisodeVideoStatus.failed) {
      return placeAtCenter(
        TextButton.icon(
          onPressed: _loadEpisode,
          icon: const Icon(Icons.replay_rounded),
          label: Text(strings.playerRetryPlayback),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xAA111C2B),
            minimumSize: const Size(44, 44),
          ),
        ),
      );
    }
    return placeAtCenter(
      Semantics(
        liveRegion: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Color(0xAA111C2B),
            borderRadius: BorderRadius.all(Radius.circular(24)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              strings.playerLoadingEpisode,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final detail = widget.onBack != null;
    final real = _canLoadVideo(widget);
    final controller = _video.controller;
    final insets = MediaQuery.viewPaddingOf(context);
    final infoBottom = detail ? math.max(31.0, insets.bottom + 15) : 31.0;

    return ColoredBox(
      color: _playerBackground,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final previewHeight = constraints.maxHeight;
          final fullHeight = detail
              ? previewHeight
              : MediaQuery.sizeOf(context).height;
          final safeWidth = constraints.maxWidth - insets.horizontal;
          final gutter = math.max(0.0, (safeWidth - _playerColumnWidth) / 2);
          final containArtwork =
              safeWidth >= wideLayoutWidth || safeWidth > previewHeight;
          final textScaler = MediaQuery.textScalerOf(context);
          final headerTextHeight = textScaler.scale(16) * 1.12;
          final headerHeight = math.max(
            _headerControlSize,
            detail
                ? headerTextHeight + textScaler.scale(9) * 1.1 + 14
                : headerTextHeight,
          );
          final top = math.max(
            insets.top + 8,
            math.min(previewHeight * .16, math.max(59.0, insets.top + 14)),
          );
          final footerHeight = math.max(
            0.0,
            previewHeight -
                top -
                headerHeight -
                _playbackControlSize -
                infoBottom,
          );
          final sideWidth = math.min(
            safeWidth * .33,
            math.max(54.0, textScaler.scale(10) * 4.8),
          );
          final compact = footerHeight < 210;
          final actions = _PlayerActions(
            horizontal: compact,
            saved: widget.saved,
            onSaved: widget.onToggleSaved,
            onEpisodes: _episodeAction,
            onNext: widget.onNext,
          );
          final info = _StoryInfo(
            title: widget.story.title,
            description:
                widget.story.description ?? strings.playerFallbackDescription,
            episode: detail ? null : widget.episode,
            onEpisodes: _episodeAction,
            showEpisodeButton: !compact,
          );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragDown: (details) {
              _dragStart = _dragEnd = details.globalPosition.dy;
            },
            onVerticalDragUpdate: (details) {
              _dragEnd = details.globalPosition.dy;
            },
            onVerticalDragEnd: (_) {
              if (_dragStart - _dragEnd > 80) widget.onNext();
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: containArtwork ? insets.left + gutter : 0,
                      right: containArtwork ? insets.right + gutter : 0,
                    ),
                    child: controller != null
                        ? Center(
                            child: AspectRatio(
                              aspectRatio: controller.value.aspectRatio,
                              child: VideoPlayer(
                                controller,
                                key: ObjectKey(controller),
                              ),
                            ),
                          )
                        : StoryCover(
                            widget.story.image,
                            fit: containArtwork ? BoxFit.contain : BoxFit.cover,
                            placeholderColor: _playerBackground,
                          ),
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x80111C2B), Color(0x00111C2B)],
                        stops: [0, .30],
                      ),
                    ),
                  ),
                ),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00111C2B), Color(0xF5111C2B)],
                        stops: [.35, 1],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  left: insets.left + gutter,
                  right: insets.right + gutter,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(19, top, 19, 0),
                        child: SizedBox(
                          height: headerHeight,
                          child: Row(
                            children: [
                              if (detail)
                                _RoundControl(
                                  label: strings.playerBack,
                                  icon: Icons.chevron_left_rounded,
                                  onPressed: widget.onBack!,
                                )
                              else
                                const SizedBox.square(
                                  dimension: _headerControlSize,
                                ),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      strings.playerNowPlaying,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        height: 1.12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (detail) ...[
                                      const SizedBox(height: 4),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: _EpisodeBadge(widget.episode),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              _RoundControl(
                                label: strings.playerEpisodes,
                                icon: Icons.list_rounded,
                                onPressed: _episodeAction,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, space) {
                            final buttonTop =
                                (fullHeight * .43 - top - headerHeight)
                                    .clamp(
                                      0.0,
                                      math.max(
                                        0.0,
                                        space.maxHeight - _playbackControlSize,
                                      ),
                                    )
                                    .toDouble();
                            return _buildPlaybackControl(
                              controller,
                              real,
                              buttonTop,
                              strings,
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(20, 0, 14, infoBottom),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: footerHeight),
                          child: compact
                              ? SingleChildScrollView(
                                  primary: false,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      actions,
                                      const SizedBox(height: 8),
                                      info,
                                    ],
                                  ),
                                )
                              : Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: SingleChildScrollView(
                                        primary: false,
                                        child: info,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    SizedBox(
                                      width: sideWidth,
                                      child: SingleChildScrollView(
                                        primary: false,
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 35,
                                          ),
                                          child: actions,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: controller == null
                      ? _PlaybackProgress(preview: !real, value: real ? 0 : .35)
                      : ValueListenableBuilder<VideoPlayerValue>(
                          valueListenable: controller,
                          builder: (context, value, child) {
                            final duration = value.duration.inMilliseconds;
                            final progress = duration > 0
                                ? value.position.inMilliseconds / duration
                                : 0.0;
                            return _PlaybackProgress(
                              value: progress.clamp(0.0, 1.0).toDouble(),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PlaybackProgress extends StatelessWidget {
  const _PlaybackProgress({required this.value, this.preview = false});

  final double value;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Semantics(
      label: preview
          ? strings.playerPreviewProgress
          : strings.playerPlaybackProgress,
      value: strings.playerProgressPercent((value * 100).round()),
      child: ColoredBox(
        color: const Color(0x55FFFFFF),
        child: SizedBox(
          height: 3,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value,
            child: const ColoredBox(color: lime),
          ),
        ),
      ),
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isPlayback = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPlayback;

  @override
  Widget build(BuildContext context) {
    final visualSize = isPlayback ? _playbackControlSize : 36.0;
    return Semantics(
      label: label,
      button: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: isPlayback ? _playbackControlSize : _headerControlSize,
            child: Center(
              child: Ink(
                width: visualSize,
                height: visualSize,
                decoration: ShapeDecoration(
                  color: isPlayback
                      ? const Color(0x44FFFFFF)
                      : const Color(0x25FFFFFF),
                  shape: CircleBorder(
                    side: isPlayback
                        ? const BorderSide(color: Color(0x70FFFFFF))
                        : BorderSide.none,
                  ),
                ),
                child: Icon(
                  icon,
                  size: isPlayback ? 22 : 20,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerActions extends StatelessWidget {
  const _PlayerActions({
    required this.horizontal,
    required this.saved,
    required this.onSaved,
    required this.onEpisodes,
    required this.onNext,
  });

  final bool horizontal;
  final bool saved;
  final VoidCallback onSaved;
  final VoidCallback onEpisodes;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final controls = [
      _SideControl(
        label: strings.playerMyList,
        icon: saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        selected: saved,
        onPressed: onSaved,
      ),
      _SideControl(
        label: strings.playerEpisodes,
        icon: Icons.grid_on_rounded,
        onPressed: onEpisodes,
      ),
      _SideControl(
        label: strings.playerNext,
        icon: Icons.swap_vert_rounded,
        onPressed: onNext,
      ),
    ];
    return horizontal
        ? Row(
            children: [
              for (final control in controls) Expanded(child: control),
            ],
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 17,
            children: controls,
          );
  }
}

class _SideControl extends StatelessWidget {
  const _SideControl({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 46),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 24),
                const SizedBox(height: 3),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryInfo extends StatelessWidget {
  const _StoryInfo({
    required this.title,
    required this.description,
    required this.episode,
    required this.onEpisodes,
    required this.showEpisodeButton,
  });

  final String title;
  final String description;
  final int? episode;
  final VoidCallback onEpisodes;
  final bool showEpisodeButton;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (episode case final number?) ...[
          _EpisodeBadge(number),
          const SizedBox(height: 9),
        ],
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.w700,
            letterSpacing: -1,
            height: 1.08,
          ),
        ),
        const SizedBox(height: 9),
        Text(
          description,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFFD6DBE1),
            fontSize: 12,
            height: 1.5,
          ),
        ),
        if (showEpisodeButton) ...[
          const SizedBox(height: 12),
          PrimaryButton(strings.playerAllEpisodes, onEpisodes),
        ],
      ],
    );
  }
}

class _EpisodeBadge extends StatelessWidget {
  const _EpisodeBadge(this.episode);

  final int episode;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: lime,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      child: Text(
        AppLocalizations.of(
          context,
        ).playerEpisodeBadge(_episodeNumber(episode)),
        maxLines: 1,
        style: const TextStyle(
          color: Color(0xFF202B25),
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: .72,
          height: 1.1,
        ),
      ),
    ),
  );
}

class _EpisodeSheet extends StatelessWidget {
  const _EpisodeSheet({
    required this.story,
    required this.episode,
    required this.unlocked,
    required this.showRewardedAd,
  });

  final Story story;
  final int episode;
  final Set<int> unlocked;
  final ShowRewardedAd showRewardedAd;

  bool _isLocked(int number) =>
      number >= firstAdEpisode && !unlocked.contains(number);

  Future<void> _selectEpisode(BuildContext context, int number) async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (!_isLocked(number)) {
      Navigator.of(context).pop((number, false));
      return;
    }

    final didUnlock = await showModalBottomSheet<bool>(
      context: context,
      routeSettings: const RouteSettings(name: 'episodeUnlock'),
      isScrollControlled: true,
      isDismissible: false,
      constraints: const BoxConstraints(maxWidth: _playerColumnWidth),
      enableDrag: false,
      useSafeArea: true,
      shape: _sheetShape,
      builder: (context) =>
          _UnlockSheet(episode: number, showRewardedAd: showRewardedAd),
    );
    if (context.mounted &&
        didUnlock == true &&
        ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop((number, true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final palette = Palette(context);
    final bodyStyle = _sheetBodyStyle(palette);
    final selectedBackground = palette.dark
        ? palette.accent
        : _selectBackground;
    final selectedText = palette.dark ? ink : Colors.white;
    final availableBackground = palette.dark
        ? palette.control
        : const Color(0xfff1f3ef);
    final lockedBackground = palette.dark ? night : availableBackground;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SheetHeading(
              title: strings.playerEpisodes,
              eyebrow: strings.playerYourStory,
            ),
            const SizedBox(height: 12),
            Text(
              strings.playerEpisodeSummary(story.title, story.episodes),
              style: bodyStyle,
            ),
            const SizedBox(height: 6),
            Text(
              strings.playerCurrentEpisode(episode),
              style: bodyStyle.copyWith(
                color: palette.text,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = math.max(
                  1,
                  math.min(8, (constraints.maxWidth + 8) ~/ 52),
                );
                return GridView.builder(
                  itemCount: story.episodes,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    mainAxisExtent: 44,
                  ),
                  itemBuilder: (context, index) {
                    final number = index + 1;
                    final current = number == episode;
                    final locked = _isLocked(number);
                    return Semantics(
                      label: locked
                          ? strings.playerLockedEpisodeCell(number)
                          : strings.playerEpisodeCell(number),
                      button: true,
                      selected: current,
                      excludeSemantics: true,
                      onTap: () => _selectEpisode(context, number),
                      child: Material(
                        color: current
                            ? selectedBackground
                            : locked
                            ? lockedBackground
                            : availableBackground,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _selectEpisode(context, number),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${_episodeNumber(number)}${locked ? ' ·' : ''}',
                                maxLines: 1,
                                style: TextStyle(
                                  color: current
                                      ? selectedText
                                      : locked
                                      ? palette.muted
                                      : palette.text,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 20),
            Text(
              strings.playerFreeEpisodes(firstAdEpisode - 1, firstAdEpisode),
              style: bodyStyle,
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle _sheetBodyStyle(Palette palette) =>
    TextStyle(color: palette.muted, fontSize: 12, height: 1.35);

class _SheetHeading extends StatelessWidget {
  const _SheetHeading({
    required this.title,
    this.eyebrow,
    this.showClose = true,
  });

  final String title;
  final String? eyebrow;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow != null) ...[
                Kicker(eyebrow!),
                const SizedBox(height: 2),
              ],
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: TextStyle(
                    color: Palette(context).text,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.84,
                    height: 1.12,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showClose)
          RoundButton(
            Icons.close_rounded,
            AppLocalizations.of(context).playerClose,
            () => Navigator.of(context).pop(),
          ),
      ],
    );
  }
}

class _UnlockSheet extends StatefulWidget {
  const _UnlockSheet({required this.episode, required this.showRewardedAd});

  final int episode;
  final ShowRewardedAd showRewardedAd;

  @override
  State<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends State<_UnlockSheet> {
  bool _showing = false;
  bool _failed = false;

  Future<void> _watchAd() async {
    if (_showing) return;
    setState(() {
      _showing = true;
      _failed = false;
    });

    var rewarded = false;
    try {
      rewarded = await widget.showRewardedAd();
    } catch (_) {
      // The episode remains locked if the ad provider cannot award a reward.
    }
    if (!mounted) return;
    if (rewarded && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _showing = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final bodyStyle = _sheetBodyStyle(Palette(context));
    final errorStyle = bodyStyle.copyWith(
      color: Theme.of(context).colorScheme.error,
    );
    return PopScope(
      canPop: !_showing,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetHeading(
                title: strings.playerUnlockEpisode(
                  _episodeNumber(widget.episode),
                ),
                showClose: !_showing,
              ),
              const SizedBox(height: 12),
              Text(strings.playerUnlockDescription, style: bodyStyle),
              const SizedBox(height: 10),
              if (_showing)
                Semantics(
                  liveRegion: true,
                  child: Text(strings.playerPreparingAd, style: bodyStyle),
                )
              else
                PrimaryButton(
                  strings.playerWatchAdToUnlock,
                  _watchAd,
                  icon: Icons.play_arrow_rounded,
                  wide: true,
                ),
              if (_failed) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(strings.playerAdUnavailable, style: errorStyle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
