import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

class AppCache {
  static const _channel = MethodChannel('shortflick/cache');

  Future<void>? _clearInProgress;

  Future<int> size() async {
    try {
      await _clearInProgress;
    } on Exception {
      // Measure what is left after a partial cleanup.
    }

    final directory = await _directory();
    var bytes = 0;
    if (directory != null) {
      await for (final entry in directory.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entry is! File) continue;
        try {
          bytes += await entry.length();
        } on PathNotFoundException {
          // The system may evict a cache file between listing and measuring it.
        }
      }
    }
    return bytes + PaintingBinding.instance.imageCache.currentSizeBytes;
  }

  Future<void> clear() => _clearInProgress ??= _clear().whenComplete(() {
    _clearInProgress = null;
  });

  Future<void> _clear() async {
    try {
      final directory = await _directory();
      if (directory == null) return;

      FileSystemException? failure;
      await for (final entry in directory.list(followLinks: false)) {
        try {
          await entry.delete(recursive: true);
        } on PathNotFoundException {
          // The cache entry has already been removed.
        } on FileSystemException catch (error) {
          failure ??= error;
        }
      }
      if (failure != null) throw failure;
    } finally {
      PaintingBinding.instance.imageCache
        ..clear()
        ..clearLiveImages();
    }
  }

  Future<Directory?> _directory() async {
    final path = await _channel.invokeMethod<String>('getDirectory');
    if (path == null || path.isEmpty) {
      throw const FileSystemException('App cache directory is unavailable.');
    }
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return null;
    if (type != FileSystemEntityType.directory) {
      throw const FileSystemException('App cache path is not a directory.');
    }
    return Directory(path);
  }
}
