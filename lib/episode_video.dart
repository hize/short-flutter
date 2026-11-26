import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

enum EpisodeVideoStatus { loading, ready, failed }

class EpisodeVideo extends ChangeNotifier {
  EpisodeVideo({required this.onCompleted});

  static const _mediaTimeout = Duration(seconds: 18);

  final VoidCallback onCompleted;
  VideoPlayerController? _player;
  EpisodeVideoStatus _status = EpisodeVideoStatus.loading;
  int _request = 0;
  bool _shouldPlay = true;
  bool _covered = false;
  bool _reportedCompletion = false;

  EpisodeVideoStatus get status => _status;
  VideoPlayerController? get controller =>
      _status == EpisodeVideoStatus.ready ? _player : null;

  Future<void> load(Future<Uri> Function() getUrl) async {
    final request = ++_request;
    _discardPlayer();
    _status = EpisodeVideoStatus.loading;
    _shouldPlay = true;
    _reportedCompletion = false;
    notifyListeners();

    try {
      final uri = await getUrl().timeout(_mediaTimeout);
      if (request != _request) return;
      if (uri.scheme != 'https' || uri.host.isEmpty) {
        throw const FormatException('Invalid episode video address.');
      }
      final player = VideoPlayerController.networkUrl(uri);
      _player = player;
      player.addListener(_onVideoChanged);
      await player.initialize().timeout(_mediaTimeout);
      if (request != _request) return;
      _status = EpisodeVideoStatus.ready;
      notifyListeners();
      await _applyPlayback();
    } catch (_) {
      if (request == _request) _fail();
    }
  }

  void setCovered(bool covered, {bool resume = true}) {
    _covered = covered;
    if (covered && (_player?.value.isCompleted ?? false)) {
      _shouldPlay = false;
    }
    if (covered || resume) unawaited(_applyPlayback());
  }

  void toggle() {
    final player = controller;
    if (player == null) return;
    _shouldPlay = !player.value.isPlaying;
    unawaited(_applyPlayback());
  }

  void clear() {
    ++_request;
    _discardPlayer();
    _status = EpisodeVideoStatus.loading;
  }

  Future<void> _applyPlayback() async {
    final player = controller;
    if (player == null) return;
    try {
      if (_shouldPlay && !_covered) {
        if (player.value.isCompleted) {
          await player.seekTo(Duration.zero);
          if (_player != player || _covered || !_shouldPlay) return;
          _reportedCompletion = false;
        }
        await player.play();
      } else {
        await player.pause();
      }
    } catch (_) {
      if (_player == player) _fail();
    }
  }

  void _onVideoChanged() {
    final value = _player?.value;
    if (value == null) return;
    if (value.hasError) {
      _fail();
      return;
    }
    if (value.isCompleted &&
        value.duration > Duration.zero &&
        !_reportedCompletion) {
      _reportedCompletion = true;
      _shouldPlay = false;
      if (!_covered) onCompleted();
    }
  }

  void _fail() {
    clear();
    _status = EpisodeVideoStatus.failed;
    notifyListeners();
  }

  void _discardPlayer() {
    final player = _player;
    _player = null;
    if (player == null) return;
    player.removeListener(_onVideoChanged);
    if (player.value.isPlaying) player.pause().ignore();
    player.dispose().ignore();
  }

  @override
  void dispose() {
    clear();
    super.dispose();
  }
}
