import 'dart:io' show HttpStatus;

import 'ndp.dart';
import 'story.dart';

class CatalogPage {
  const CatalogPage({
    required this.stories,
    required this.nextOffset,
    required this.hasMore,
    this.cardItems = const [],
  });

  final List<Story> stories;
  final List<Story> cardItems;
  final int nextOffset;
  final bool hasMore;
}

class CatalogClient {
  const CatalogClient(this._client);

  static final _dramaIdFormat = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9_-]*$');
  final NdpClient _client;

  Future<CatalogPage> home({int offset = 0, String type = '10'}) => _load(
    '/overseas/dramas/listhwapp/public',
    'all',
    offset: offset,
    limit: 20,
    type: type,
  );

  Future<CatalogPage> feed({int offset = 0}) =>
      _load('/overseas/dramas/feed/public', 'items', offset: offset, limit: 10);

  Future<Uri> episodeUrl(Story story, int episode) async {
    RangeError.checkValueInInterval(episode, 1, story.episodes, 'episode');
    if (!_isDramaId(story.id)) {
      throw const FormatException('This story has no playback ID.');
    }

    final media = await _episodeUrlForId(story.id, episode);
    if (media != null) return media;

    final originId = story.originId;
    if (originId != null && originId != story.id && _isDramaId(originId)) {
      final fallback = await _episodeUrlForId(originId, episode);
      if (fallback != null) return fallback;
    }
    throw const FormatException('This episode has no available video.');
  }

  Future<Uri?> _episodeUrlForId(String id, int episode) async {
    final Map<String, dynamic> response;
    try {
      response = await _client.get('/overseas/timer/rl_dramas_feed/public', {
        'dramaId': id,
        'offset': '${episode - 1}',
        'limit': '1',
      });
    } on NdpHttpException catch (error) {
      if (error.statusCode == HttpStatus.notFound) return null;
      rethrow;
    }

    final rows = _rows(response, 'items');
    if (rows.isEmpty) return null;
    if (rows.length != 1 || rows.single is! Map<Object?, Object?>) {
      throw const FormatException('Invalid episode response.');
    }
    final row = rows.single as Map<Object?, Object?>;
    final reportedId = _id(row['id']);
    final normalizedId = id.startsWith('rl-') ? id.substring(3) : id;
    // The CSJ branch reports zero-based positions; other sources report sequences.
    final expectedPosition = normalizedId.contains('csj-')
        ? episode - 1
        : episode;
    if ((reportedId != id && reportedId != normalizedId) ||
        _number(row['pos']) != expectedPosition) {
      throw const FormatException('Episode response does not match selection.');
    }

    return _httpsUrl(row['originalVideoUrl']);
  }

  Future<CatalogPage> _load(
    String path,
    String collection, {
    required int offset,
    required int limit,
    String? type,
  }) async {
    final response = await _client.get(path, {
      'offset': '$offset',
      'limit': '$limit',
      'type': ?type,
    });
    final rows = _rows(response, collection);
    final categories = <String, String>{};
    for (final category in _rows(
      response,
      'type_hw',
    ).whereType<Map<Object?, Object?>>()) {
      final id = _id(category['id']);
      final name = _text(category['name']);
      if (id != null && name != null) categories[id] = name;
    }

    return CatalogPage(
      stories: _stories(rows, categories),
      nextOffset: offset + rows.length,
      hasMore: rows.length >= limit,
      cardItems: type != null && offset == 0
          ? _stories(_rows(response, 'cardItems'), categories)
          : const [],
    );
  }

  static List<Story> _stories(
    List<Object?> rows,
    Map<String, String> categories,
  ) {
    final results = <String, Story>{};
    for (final row in rows.whereType<Map<Object?, Object?>>()) {
      final story = _story(row, categories);
      if (story != null) results.putIfAbsent(story.id, () => story);
    }
    return List.unmodifiable(results.values);
  }

  static List<Object?> _rows(Map<String, dynamic> response, String name) {
    final value = response[name];
    if (value == null) return const [];
    if (value is List) return value;
    throw FormatException('Invalid drama catalog field: $name');
  }

  static Story? _story(
    Map<Object?, Object?> row,
    Map<String, String> categories,
  ) {
    final legacyId = _id(row['originDramaId']);
    final originId = legacyId == '0' ? null : legacyId;
    final id = _id(row['id']) ?? originId;
    final title = _text(row['title']);
    final episodes = _number(row['totalOfEpisodes']);
    if (id == null || title == null || episodes == null || episodes < 1) {
      return null;
    }

    final category = _id(row['classifyId']);
    final genre = categories[category] ?? _text(row['classifyId']) ?? 'Other';
    return Story(
      id,
      title,
      genre,
      episodes,
      _httpsUrl(row['coverImgUrl'])?.toString() ?? '',
      description: _text(row['introduce']),
      originId: originId,
    );
  }

  static bool _isDramaId(String value) =>
      value != '0' && _dramaIdFormat.hasMatch(value);

  static int? _number(Object? value) =>
      value is int ? value : int.tryParse(_text(value) ?? '');

  static Uri? _httpsUrl(Object? value) {
    final uri = Uri.tryParse(_text(value) ?? '');
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
    return switch (uri.scheme) {
      'https' => uri,
      'http' => uri.replace(scheme: 'https'),
      _ => null,
    };
  }

  static String? _id(Object? value) => value is int ? '$value' : _text(value);

  static String? _text(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
