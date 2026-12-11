import 'dart:async';
import 'dart:math' as math;

// Keep using the SDK export for compatibility with Flutter 3.35–3.50.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'design.dart';
import 'episode_api.dart';
import 'episode_video.dart';
import 'l10n/app_localizations.dart';
import 'rewarded_ads.dart';
import 'story.dart';

const _playerBackground = Color(0xFF111C2B);
const _selectBackground = Color(0xFF1C2938);
const _playerColumnWidth = 520.0;
const _headerControlSize = 44.0;
const _playbackControlSize = 55.0;
const _verticalSwipeDistance = 80.0;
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
    required this.onToggleSaved,
    required this.onNext,
    required this.onUnlock,
    required this.showRewardedAd,
    required this.episodeApi,
    required this.onOpenDetail,
    required this.onTogglePlayback,
    this.loadPlaybackUrl,
    this.playbackActive = true,
    this.onBack,
    this.onBrowse,
    this.browsing = false,
  });

  final Story story;
  final int episode;
  final bool playing;
  final bool saved;
  final VoidCallback onToggleSaved;
  final VoidCallback onNext;
  final void Function(int episode, int count, bool announce) onUnlock;
  final ShowRewardedAd showRewardedAd;
  final EpisodeApi episodeApi;
  final VoidCallback onOpenDetail;
  final VoidCallback onTogglePlayback;
  final Future<Uri> Function(Story, int)? loadPlaybackUrl;
  final bool playbackActive;
  final VoidCallback? onBack;
  final VoidCallback? onBrowse;
  final bool browsing;

  @override
  State<StoryPlayer> createState() => _StoryPlayerState();
}

class _StoryPlayerState extends State<StoryPlayer> {
  late final _video = EpisodeVideo(onCompleted: _onVideoCompleted);
  (String, int)? _authorizedEpisode;
  bool _showingEpisodes = false;
  bool _unlockingEpisode = false;
  double _dragStart = 0;
  double _dragEnd = 0;

  (String, int) get _currentEpisode => (widget.story.id, widget.episode);

  bool get _needsAuthorization =>
      widget.onBack != null && _authorizedEpisode != _currentEpisode;

  bool get _canLoadVideo =>
      !_needsAuthorization &&
      widget.loadPlaybackUrl != null &&
      widget.episode >= 1 &&
      widget.episode <= widget.story.episodes;

  @override
  void initState() {
    super.initState();
    _video.addListener(_rebuildVideo);
    _video.setCovered(!widget.playbackActive);
    _updateEpisode();
  }

  @override
  void didUpdateWidget(StoryPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.loadPlaybackUrl == null) !=
            (widget.loadPlaybackUrl == null) ||
        oldWidget.story.id != widget.story.id ||
        oldWidget.episode != widget.episode) {
      _video.setCovered(
        _showingEpisodes || !widget.playbackActive,
        resume: false,
      );
      _updateEpisode();
    } else if (oldWidget.playbackActive != widget.playbackActive) {
      _video.setCovered(_showingEpisodes || !widget.playbackActive);
    }
  }

  void _rebuildVideo() => setState(() {});

  void _onVideoCompleted() {
    final fromFeed = widget.onBack == null;
    final episode = widget.episode;
    unawaited(
      widget.episodeApi.reportCompleted(
        widget.story,
        episode,
        fromFeed: fromFeed,
      ),
    );
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!widget.playbackActive ||
        _showingEpisodes ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    if (fromFeed) {
      widget.onNext();
    } else if (episode < widget.story.episodes) {
      unawaited(_episodeAction(target: episode + 1, announce: false));
    }
  }

  void _loadEpisode() {
    if (!_canLoadVideo) {
      _video.clear();
      return;
    }
    final story = widget.story;
    final episode = widget.episode;
    final load = widget.loadPlaybackUrl!;
    unawaited(_video.load(() => load(story, episode)));
  }

  void _updateEpisode() {
    _loadEpisode();
    if (!_needsAuthorization) return;
    final current = _currentEpisode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && current == _currentEpisode) {
        unawaited(_authorizeCurrent());
      }
    });
  }

  Future<void> _authorizeCurrent() async {
    if (!_needsAuthorization ||
        _showingEpisodes ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _showingEpisodes = true;
    try {
      await _unlockSelection(widget.episode, announce: false);
    } finally {
      _showingEpisodes = false;
    }
  }

  @override
  void dispose() {
    _video.removeListener(_rebuildVideo);
    _video.dispose();
    super.dispose();
  }

  Future<void> _episodeAction({int? target, bool announce = true}) async {
    if (widget.onBack == null) {
      widget.onOpenDetail();
      return;
    }
    if (_showingEpisodes || ModalRoute.of(context)?.isCurrent != true) return;
    _showingEpisodes = true;
    _video.setCovered(true);
    final story = widget.story;
    final currentEpisode = widget.episode;
    final playerRoute = ModalRoute.of(context);
    var resume = true;
    bool selectionIsCurrent() =>
        widget.story.id == story.id &&
        widget.episode == currentEpisode &&
        playerRoute?.isCurrent == true;

    try {
      final episode = target ?? await _pickEpisode(story, currentEpisode);
      if (episode == null || !mounted || !selectionIsCurrent()) return;

      if (await _unlockSelection(episode, announce: announce)) {
        resume = episode == currentEpisode;
      }
    } finally {
      _showingEpisodes = false;
      if (mounted) _video.setCovered(!widget.playbackActive, resume: resume);
    }
  }

  Future<int?> _pickEpisode(Story story, int currentEpisode) async {
    ModalRoute<int>? picker;
    final episode = await showModalBottomSheet<int>(
      context: context,
      routeSettings: const RouteSettings(name: 'episodePicker'),
      isScrollControlled: true,
      useSafeArea: true,
      shape: _sheetShape,
      constraints: const BoxConstraints(maxWidth: _playerColumnWidth),
      sheetAnimationStyle: const AnimationStyle(reverseDuration: Duration.zero),
      builder: (context) {
        picker = ModalRoute.of<int>(context);
        return LayoutBuilder(
          builder: (context, constraints) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .75),
            child: _EpisodeSheet(story: story, episode: currentEpisode),
          ),
        );
      },
    );
    if (episode != null) await picker?.completed;
    return episode;
  }

  Future<bool> _unlockSelection(int episode, {required bool announce}) async {
    final story = widget.story;
    final current = _currentEpisode;
    final route = ModalRoute.of(context);
    bool selectionIsCurrent() =>
        mounted && current == _currentEpisode && route?.isCurrent == true;

    final count = await _requestUnlock(story, episode, selectionIsCurrent);
    if (count == null || !selectionIsCurrent()) return false;
    final loadCurrent = _needsAuthorization && episode == widget.episode;
    _authorizedEpisode = (story.id, episode);
    widget.onUnlock(episode, count, announce);
    if (loadCurrent) _loadEpisode();
    return true;
  }

  Future<int?> _requestUnlock(
    Story story,
    int episode,
    bool Function() selectionIsCurrent,
  ) async {
    final api = widget.episodeApi;
    final showAd = widget.showRewardedAd;
    Future<Map<String, Object?>>? ad;

    Future<int> unlockWithoutAd() => api.unlock(story, episode, const {});
    Future<int> unlockWithAd() async {
      final info = await (ad ??= _watchUnlockAd(showAd));
      return api.unlock(story, episode, info);
    }

    setState(() => _unlockingEpisode = true);
    try {
      final decision = await api.tryUnlock(story, episode);
      if (!mounted || !selectionIsCurrent()) return null;
      if (!decision.showAd) return await unlockWithoutAd();
      if (decision.style == EpisodeUnlockStyle.directAd) {
        return await unlockWithAd();
      }

      setState(() => _unlockingEpisode = false);
      const settings = RouteSettings(name: 'episodeUnlock');
      if (decision.style == EpisodeUnlockStyle.reward) {
        return await showDialog<int>(
          context: context,
          routeSettings: settings,
          barrierDismissible: false,
          useRootNavigator: false,
          builder: (context) => _UnlockPrompt(
            episode: episode,
            reward: decision,
            unlock: unlockWithoutAd,
          ),
        );
      }
      return await showModalBottomSheet<int>(
        context: context,
        routeSettings: settings,
        isScrollControlled: true,
        isDismissible: false,
        constraints: const BoxConstraints(maxWidth: 420),
        enableDrag: false,
        useSafeArea: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (context) =>
            _UnlockPrompt(episode: episode, unlock: unlockWithAd),
      );
    } catch (_) {
      if (mounted && selectionIsCurrent()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).playerUnlockFailed),
          ),
        );
      }
      return null;
    } finally {
      if (mounted && _unlockingEpisode) {
        setState(() => _unlockingEpisode = false);
      }
    }
  }

  void _nextStory() {
    if (!_showingEpisodes) widget.onNext();
  }

  void _handleVerticalSwipe() {
    final distance = _dragStart - _dragEnd;
    if (distance.abs() <= _verticalSwipeDistance) return;
    if (widget.onBack == null) {
      if (distance > 0) _nextStory();
      return;
    }
    final target = widget.episode + (distance > 0 ? 1 : -1);
    if (target >= 1 && target <= widget.story.episodes) {
      unawaited(_episodeAction(target: target));
    }
  }

  static Future<Map<String, Object?>> _watchUnlockAd(
    ShowRewardedAd show,
  ) async {
    try {
      return await show();
    } catch (_) {
      return const {};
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

    if (_unlockingEpisode) {
      return placeAtCenter(
        CircularProgressIndicator(
          color: Colors.white,
          semanticsLabel: strings.playerUnlockingEpisode,
        ),
      );
    }

    if (_needsAuthorization) {
      return placeAtCenter(
        TextButton.icon(
          onPressed: _authorizeCurrent,
          icon: const Icon(Icons.lock_outline_rounded),
          label: Text(
            strings.playerUnlockEpisode(_episodeNumber(widget.episode)),
          ),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xAA111C2B),
            minimumSize: const Size(44, 44),
          ),
        ),
      );
    }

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
      SizedBox.square(
        dimension: _playbackControlSize,
        child: Center(
          child: SizedBox.square(
            dimension: 28,
            child: Semantics(
              container: true,
              liveRegion: true,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
                semanticsLabel: strings.playerLoadingEpisode,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _videoSurface(VideoPlayerController? controller, BoxFit fit) {
    final videoSize = controller?.value.size ?? Size.zero;
    return ExcludeSemantics(
      child: controller == null
          ? StoryCover(
              widget.story.image,
              fit: fit,
              placeholderColor: _playerBackground,
            )
          : FittedBox(
              fit: fit,
              clipBehavior: Clip.hardEdge,
              child: SizedBox.fromSize(
                size: videoSize.isEmpty || !videoSize.isFinite
                    ? const Size.square(1)
                    : videoSize,
                child: VideoPlayer(controller, key: ObjectKey(controller)),
              ),
            ),
    );
  }

  Widget _progressOverlay(VideoPlayerController? controller, bool real) =>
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
      );

  Widget _browsePreview(
    VideoPlayerController? controller,
    bool real,
    EdgeInsets insets,
    AppLocalizations strings,
  ) => ColoredBox(
    color: _playerBackground,
    child: Padding(
      padding: EdgeInsets.only(
        left: insets.left,
        top: insets.top,
        right: insets.right,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          fit: StackFit.expand,
          children: [
            _videoSurface(
              controller,
              MediaQuery.orientationOf(context) == Orientation.landscape
                  ? BoxFit.cover
                  : BoxFit.contain,
            ),
            _buildPlaybackControl(
              controller,
              real,
              math.max(0.0, (constraints.maxHeight - _playbackControlSize) / 2),
              strings,
            ),
            _progressOverlay(controller, real),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final detail = widget.onBack != null;
    final real = _canLoadVideo;
    final controller = _video.controller;
    final insets = MediaQuery.viewPaddingOf(context);
    if (widget.browsing) {
      return _browsePreview(controller, real, insets, strings);
    }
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
          final textScaler = MediaQuery.textScalerOf(context);
          final headerHeight = detail
              ? math.max(_headerControlSize, textScaler.scale(16) * 1.12)
              : _headerControlSize;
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
            onNext: _nextStory,
            onBrowse: widget.onBrowse,
          );
          final info = _StoryInfo(
            title: widget.story.title,
            description:
                widget.story.description ?? strings.playerFallbackDescription,
            episode: detail ? null : widget.episode,
            onEpisodes: _episodeAction,
            showEpisodeButton: !compact,
          );

          final playback = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragDown: (details) {
              _dragStart = _dragEnd = details.globalPosition.dy;
            },
            onVerticalDragUpdate: (details) {
              _dragEnd = details.globalPosition.dy;
            },
            onVerticalDragEnd: (_) => _handleVerticalSwipe(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _videoSurface(controller, BoxFit.cover),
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
                  left: gutter,
                  right: gutter,
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(19, top, 19, 0),
                        child: SizedBox(
                          height: headerHeight,
                          child: Row(
                            children: [
                              if (detail) ...[
                                _RoundControl(
                                  label: strings.playerBack,
                                  icon: Icons.chevron_left_rounded,
                                  onPressed: widget.onBack!,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    strings.playerEpisodeBadge(
                                      _episodeNumber(widget.episode),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      height: 1.12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ] else ...[
                                const Spacer(),
                                _RoundControl(
                                  label: strings.playerEpisodes,
                                  icon: Icons.list_rounded,
                                  onPressed: _episodeAction,
                                ),
                              ],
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
                _progressOverlay(controller, real),
              ],
            ),
          );
          return Padding(
            padding: EdgeInsets.only(left: insets.left, right: insets.right),
            child: playback,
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
      container: true,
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
    this.onBrowse,
  });

  final bool horizontal;
  final bool saved;
  final VoidCallback onSaved;
  final VoidCallback onEpisodes;
  final VoidCallback onNext;
  final VoidCallback? onBrowse;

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
      if (onBrowse case final browse?)
        _SideControl(
          label: strings.playerBrowse,
          icon: Icons.video_library_outlined,
          onPressed: browse,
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
  const _EpisodeSheet({required this.story, required this.episode});

  final Story story;
  final int episode;

  void _selectEpisode(BuildContext context, int number) {
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(number);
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
                    return Semantics(
                      label: strings.playerEpisodeCell(number),
                      button: true,
                      selected: current,
                      excludeSemantics: true,
                      onTap: () => _selectEpisode(context, number),
                      child: Material(
                        color: current
                            ? selectedBackground
                            : availableBackground,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _selectEpisode(context, number),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                _episodeNumber(number),
                                maxLines: 1,
                                style: TextStyle(
                                  color: current ? selectedText : palette.text,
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
    this.leading,
    this.showClose = true,
  });

  final String title;
  final String? eyebrow;
  final Widget? leading;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (leading case final icon?) ...[icon, const SizedBox(width: 12)],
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

class _UnlockPrompt extends StatefulWidget {
  const _UnlockPrompt({
    required this.episode,
    required this.unlock,
    this.reward,
  });

  final int episode;
  final Future<int> Function() unlock;
  final EpisodeUnlockDecision? reward;

  @override
  State<_UnlockPrompt> createState() => _UnlockPromptState();
}

class _UnlockPromptState extends State<_UnlockPrompt> {
  bool _busy = false;
  bool _failed = false;

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });

    try {
      final count = await widget.unlock();
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(count);
        return;
      }
    } catch (_) {
      // Keep the prompt available for a retry.
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final palette = Palette(context);
    final bodyStyle = _sheetBodyStyle(palette).copyWith(fontSize: 13);
    final errorStyle = bodyStyle.copyWith(
      color: Theme.of(context).colorScheme.error,
    );
    final error = Semantics(
      liveRegion: true,
      child: Text(
        strings.playerUnlockFailed,
        textAlign: TextAlign.center,
        style: errorStyle,
      ),
    );
    final title = strings.playerUnlockEpisode(_episodeNumber(widget.episode));
    if (widget.reward case final reward?) {
      return PopScope(
        canPop: !_busy,
        child: AlertDialog(
          scrollable: true,
          backgroundColor: palette.surface,
          icon: Icon(Icons.card_giftcard_rounded, color: palette.accent),
          title: Text(title, textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              if (reward.rewardAmount case final amount?)
                Text(
                  amount,
                  textAlign: TextAlign.center,
                  style: heading(34).copyWith(color: palette.text),
                ),
              if (_busy)
                CircularProgressIndicator(
                  semanticsLabel: strings.playerUnlockingEpisode,
                ),
              if (_failed) error,
            ],
          ),
          actions: [
            TextButton(
              onPressed: _busy ? null : _submit,
              child: Text(reward.cancelLabel ?? strings.playerCancelReward),
            ),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(reward.claimLabel ?? strings.playerClaimReward),
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHeading(
                title: title,
                leading: DecoratedBox(
                  decoration: BoxDecoration(
                    color: palette.control,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: SizedBox.square(
                    dimension: 44,
                    child: Icon(
                      Icons.lock_outline_rounded,
                      color: palette.accent,
                    ),
                  ),
                ),
                showClose: !_busy,
              ),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: _busy
                    ? Semantics(
                        liveRegion: true,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.control,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              spacing: 10,
                              children: [
                                SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    color: palette.accent,
                                    strokeWidth: 2,
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    strings.playerPreparingAd,
                                    style: bodyStyle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : PrimaryButton(
                        strings.playerWatchAdToUnlock,
                        _submit,
                        icon: Icons.play_arrow_rounded,
                        wide: true,
                      ),
              ),
              const SizedBox(height: 12),
              Text(
                strings.playerUnlockDescription,
                textAlign: TextAlign.center,
                style: bodyStyle,
              ),
              if (_failed) ...[const SizedBox(height: 12), error],
            ],
          ),
        ),
      ),
    );
  }
}
