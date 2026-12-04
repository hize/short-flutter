import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'l10n/app_localizations.dart';
import 'story.dart';

class Library extends ChangeNotifier {
  Library(this._preferences, {Locale? systemLocale})
    : _systemLanguage =
          AppLanguage.fromCode(systemLocale?.languageCode) ??
          AppLanguage.english {
    final raw = _preferences.get(_key);
    if (raw is! String) return;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return;
    }
    if (decoded is! Map<String, dynamic>) return;

    final snapshots = decoded['stories'];
    if (snapshots is Map<String, dynamic>) {
      for (final entry in snapshots.entries) {
        final item = entry.value;
        if (item is! Map<String, dynamic>) continue;
        final title = item['title'];
        final count = item['episodes'];
        if (title is! String || count is! int || count < 1) continue;
        _stories[entry.key] = Story(
          entry.key,
          title,
          item['genre'] as String? ?? '',
          count,
          item['image'] as String? ?? '',
          description: item['description'] as String?,
          originId: item['originId'] as String?,
        );
      }
    }
    dark = decoded['dark'] == true;
    if (decoded.containsKey('languageOverride')) {
      _languageOverride = AppLanguage.fromCode(decoded['languageOverride']);
    } else {
      // Older saves recorded the English default on every library write.
      final legacyLanguage = AppLanguage.fromCode(decoded['language']);
      if (legacyLanguage != AppLanguage.english) {
        _languageOverride = legacyLanguage;
      }
    }
    _saved.addAll(_storedIds(decoded['saved']));
    _history.addAll(_storedIds(decoded['history']));
    final episodes = decoded['episodes'];
    final access = decoded['unlocked'];
    final previousFirstAdEpisode = decoded['firstAdEpisode'] ?? 9;
    for (final story in _stories.values) {
      final id = story.id;
      final legacyId = id.startsWith('demo:') ? id.substring(5) : null;
      final unlocked = access is Map ? access[id] ?? access[legacyId] : null;
      if (unlocked is List) {
        _unlocked[id] = unlocked
            .whereType<int>()
            .where(
              (number) => number >= firstAdEpisode && number <= story.episodes,
            )
            .toSet();
      }
      final episode = episodes is Map
          ? episodes[id] ?? episodes[legacyId]
          : null;
      if (episode is! int || episode < 1 || episode > story.episodes) continue;
      // Preserve the last episode if it was free in the saved version.
      if (episode >= firstAdEpisode &&
          previousFirstAdEpisode is int &&
          episode < previousFirstAdEpisode) {
        _unlocked.putIfAbsent(id, () => {}).add(episode);
      }
      if (isAvailable(id, episode)) _episodes[id] = episode;
    }
  }

  static const _key = 'storyframe.library.v1';
  final SharedPreferences _preferences;
  final AppLanguage _systemLanguage;
  final Map<String, Story> _stories = {
    for (final story in stories) story.id: story,
  };
  final Set<String> _saved = {};
  final List<String> _history = [];
  final Map<String, int> _episodes = {};
  final Map<String, Set<int>> _unlocked = {};
  Future<void>? _pendingSave;
  AppLanguage? _languageOverride;
  bool dark = false;
  bool playing = false;
  String? message;
  Timer? _toastTimer;

  Set<String> get saved => Set.unmodifiable(_saved);
  List<String> get history => List.unmodifiable(_history);
  Story? get mostRecent => _history.isEmpty ? null : _stories[_history.first];
  AppLanguage get language => _languageOverride ?? _systemLanguage;
  AppLocalizations get _strings => lookupAppLocalizations(language.locale);

  Story? storyFor(String id) => _stories[id];

  Iterable<String> _storedIds(Object? value) sync* {
    if (value is! List) return;
    final seen = <String>{};
    for (final savedId in value) {
      final id = savedId is int ? 'demo:$savedId' : savedId;
      if (id is String && _stories.containsKey(id) && seen.add(id)) yield id;
    }
  }

  int episodeFor(String id) {
    final episode = _episodes[id] ?? 1;
    return isAvailable(id, episode) ? episode : 1;
  }

  Set<int> unlockedFor(String id) => _unlocked[id] ?? const {};

  bool isAvailable(String id, int episode) =>
      episode >= 1 &&
      episode <= (_stories[id]?.episodes ?? 0) &&
      (episode < firstAdEpisode || unlockedFor(id).contains(episode));

  void open(Story story) {
    _recordWatch(story);
    notifyListeners();
  }

  void selectEpisode(Story story, int episode) {
    _stories[story.id] = story;
    if (!isAvailable(story.id, episode)) return;
    _episodes[story.id] = episode;
    _recordWatch(story);
    toast(_strings.libraryEpisodeSelected(episode));
  }

  void unlockEpisode(Story story, int episode) {
    if (episode < firstAdEpisode || episode > story.episodes) return;
    _unlocked.putIfAbsent(story.id, () => {}).add(episode);
    _episodes[story.id] = episode;
    _recordWatch(story);
    toast(_strings.libraryEpisodeUnlocked);
  }

  void toggleSaved(Story story) {
    _stories[story.id] = story;
    final removed = _saved.remove(story.id);
    if (!removed) _saved.add(story.id);
    _save();
    toast(
      removed ? _strings.libraryRemovedFromList : _strings.libraryAddedToList,
    );
  }

  void toggleTheme() {
    dark = !dark;
    _save();
    notifyListeners();
  }

  void setLanguage(AppLanguage language) {
    if (_languageOverride == language) return;
    _languageOverride = language;
    _toastTimer?.cancel();
    message = null;
    _save();
    notifyListeners();
  }

  void togglePlayback(Story story) {
    playing = !playing;
    if (playing) _recordWatch(story);
    toast(_strings.libraryPlaybackPreview);
  }

  void toast(String text) {
    _toastTimer?.cancel();
    message = text;
    notifyListeners();
    _toastTimer = Timer(const Duration(milliseconds: 2200), () {
      message = null;
      notifyListeners();
    });
  }

  void _recordWatch(Story story) {
    _stories[story.id] = story;
    _history
      ..remove(story.id)
      ..insert(0, story.id);
    _save();
  }

  void _save() {
    final encoded = jsonEncode({
      'dark': dark,
      'languageOverride': _languageOverride?.code,
      'saved': _saved.toList(),
      'history': _history,
      'firstAdEpisode': firstAdEpisode,
      'episodes': _episodes,
      'unlocked': _unlocked.map((id, values) => MapEntry(id, values.toList())),
      'stories': {
        for (final id in {..._history, ..._saved})
          if (!id.startsWith('demo:'))
            if (_stories[id] case final story?)
              id: {
                'title': story.title,
                'genre': story.genre,
                'episodes': story.episodes,
                'image': story.image,
                'description': story.description,
                'originId': story.originId,
              },
      },
    });
    final pending = _pendingSave;
    _pendingSave = pending == null
        ? _write(encoded)
        : pending.then((_) => _write(encoded));
  }

  Future<void> _write(String encoded) async {
    try {
      if (!await _preferences.setString(_key, encoded)) {
        debugPrint('Could not save the ShortFlick library.');
      }
    } on Exception catch (error) {
      debugPrint('Could not save the ShortFlick library: $error');
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }
}
