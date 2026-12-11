import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'ndp.dart';
import 'story.dart';

enum EpisodeUnlockStyle { directAd, standard, reward }

class EpisodeUnlockDecision {
  const EpisodeUnlockDecision({
    required this.showAd,
    required this.style,
    this.rewardAmount,
    this.claimLabel,
    this.cancelLabel,
  });

  factory EpisodeUnlockDecision.fromJson(Map<String, dynamic> json) {
    final showAd = json['showAd'] ?? json['showad'];
    final adFlag = _integer(showAd);
    final needsAd = switch (showAd) {
      bool value => value,
      String value when value.trim().toLowerCase() == 'true' => true,
      String value when value.trim().toLowerCase() == 'false' => false,
      _ when adFlag != null => adFlag > 0,
      _ => throw const FormatException('Missing episode ad decision.'),
    };
    final amount = json['rmb'];
    return EpisodeUnlockDecision(
      showAd: needsAd,
      style: switch (_integer(json['style'])) {
        -1 => EpisodeUnlockStyle.directAd,
        1 => EpisodeUnlockStyle.reward,
        _ => EpisodeUnlockStyle.standard,
      },
      rewardAmount: amount is num ? amount.toString() : _text(amount),
      claimLabel: _text(json['button']),
      cancelLabel: _text(json['button2']),
    );
  }

  final bool showAd;
  final EpisodeUnlockStyle style;
  final String? rewardAmount;
  final String? claimLabel;
  final String? cancelLabel;
}

class EpisodeApi {
  const EpisodeApi(this._client);

  final NdpClient _client;

  Future<EpisodeUnlockDecision> tryUnlock(Story story, int episode) async {
    try {
      return EpisodeUnlockDecision.fromJson(
        await _client.get('/overseas/timer/try-unlock-drama/public', {
          ..._unlockParameters(story, episode),
          'scene': 'player',
        }),
      );
    } catch (error) {
      _logFailure('precheck', error);
      rethrow;
    }
  }

  Future<int> unlock(Story story, int episode, Map<String, Object?> ad) async {
    final Map<String, dynamic> response;
    try {
      response = await _client.post('/overseas/timer/unlock-drama', {
        ..._unlockParameters(story, episode),
        'ad': jsonEncode(ad),
      }, formWithoutNdp: true);
    } catch (error) {
      _logFailure('submission', error);
      rethrow;
    }
    final data = response['data'];
    final count = _integer(
      response['unlockCount'] ?? (data is Map ? data['unlockCount'] : null),
    );
    if (count == null || count < 1) {
      if (kDebugMode) {
        debugPrint('Episode unlock grant count: ${count ?? 'missing'}');
      }
      throw const FormatException('The episode was not unlocked.');
    }
    return count;
  }

  static void _logFailure(String stage, Object error) {
    if (!kDebugMode) return;
    final reason = error is NdpHttpException
        ? 'HTTP ${error.statusCode}'
        : error.runtimeType;
    debugPrint('Episode unlock $stage failed: $reason');
  }

  Future<void> reportCompleted(
    Story story,
    int episode, {
    required bool fromFeed,
  }) async {
    try {
      await _client.get('/overseas/timer/drama-video-completed/public', {
        ..._episodeParameters(story, episode),
        'total': '${story.episodes}',
        'scene': fromFeed ? 'dramaFeed' : 'player',
      });
    } catch (_) {
      // A reporting failure must not interrupt playback or feed navigation.
    }
  }

  static Map<String, String> _episodeParameters(Story story, int episode) => {
    'dramaId': story.id,
    'dramaPos': '$episode',
    'dramaSrc': story.source ?? '',
    'name': story.title,
    'refer': story.scene ?? '',
  };

  static Map<String, String> _unlockParameters(Story story, int episode) => {
    ..._episodeParameters(story, episode),
    'image': story.image,
    'action': '0',
  };
}

int? _integer(Object? value) =>
    value is int ? value : int.tryParse(_text(value) ?? '');

String? _text(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
