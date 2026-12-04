import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/app_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'clears cache contents and image bytes while preserving preferences',
    () async {
      final sandbox = await Directory.systemTemp.createTemp(
        'shortflick-cache-',
      );
      addTearDown(() => sandbox.delete(recursive: true));
      final directory = await Directory('${sandbox.path}/cache').create();
      final outside = await Directory('${sandbox.path}/persistent').create();
      final sentinel = await File(
        '${outside.path}/settings.json',
      ).writeAsString('{"language":"es"}');
      final nested = await Directory('${directory.path}/nested').create();
      await File('${directory.path}/cover.bin').writeAsBytes([1, 2, 3]);
      await File('${nested.path}/segment.bin').writeAsBytes([4, 5, 6, 7, 8]);
      await Link('${directory.path}/outside-directory').create(outside.path);
      await Link('${nested.path}/outside-file').create(sentinel.path);

      const channel = MethodChannel('shortflick/cache');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'getDirectory');
        return directory.path;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      SharedPreferences.setMockInitialValues({'language': 'es'});
      final preferences = await SharedPreferences.getInstance();
      final images = PaintingBinding.instance.imageCache;
      images.clear();
      images.clearLiveImages();
      addTearDown(() {
        images.clear();
        images.clearLiveImages();
      });

      const imageWidth = 2;
      const imageHeight = 3;
      final recorder = ui.PictureRecorder();
      ui.Canvas(
        recorder,
      ).drawColor(const ui.Color(0xff334455), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final decoded = picture.toImageSync(imageWidth, imageHeight);
      picture.dispose();
      images.putIfAbsent(
        'cache-test-image',
        () => OneFrameImageStreamCompleter(
          Future.value(ImageInfo(image: decoded)),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(images.currentSizeBytes, imageWidth * imageHeight * 4);

      final cache = AppCache();
      expect(await cache.size(), 8 + images.currentSizeBytes);
      await Future.wait([cache.clear(), cache.clear()]);

      expect(await cache.size(), 0);
      expect(images.currentSizeBytes, 0);
      expect(await directory.exists(), isTrue);
      expect(await directory.list(followLinks: false).toList(), isEmpty);
      expect(await sentinel.readAsString(), '{"language":"es"}');
      await preferences.reload();
      expect(preferences.getString('language'), 'es');
    },
  );
}
