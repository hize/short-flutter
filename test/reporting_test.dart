import 'dart:async';
import 'dart:convert';
import 'dart:ui' show AppLifecycleState;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storyframe/reporting.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences preferences;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  test(
    'reports observed lifecycle and page entries once per transition',
    () async {
      final sent = <Map<String, Object?>>[];
      final reporting = AppReporting(preferences, (batch) async {
        sent.addAll(batch);
      });
      addTearDown(reporting.dispose);

      reporting.start();
      reporting.lifecycleChanged(AppLifecycleState.resumed);
      reporting.pageEntered(ReportingPage.home);
      reporting.pageEntered(ReportingPage.home);
      reporting.pageEntered(ReportingPage.episodePicker);
      reporting.lifecycleChanged(AppLifecycleState.inactive);
      reporting.lifecycleChanged(AppLifecycleState.hidden);
      reporting.lifecycleChanged(AppLifecycleState.paused);
      reporting.lifecycleChanged(AppLifecycleState.paused);
      reporting.lifecycleChanged(AppLifecycleState.resumed);
      reporting.terminate();
      reporting.lifecycleChanged(AppLifecycleState.detached);
      await reporting.flush();

      expect(sent.map((item) => item['event']), [
        'enterFore',
        'viewAppear',
        'viewAppear',
        'enterBack',
        'enterFore',
        'terminate',
      ]);
      expect(sent.map((item) => item['page']), [
        'launch',
        'home',
        'episode_picker',
        'episode_picker',
        'episode_picker',
        'episode_picker',
      ]);
      expect(sent[1]['refer'], 'launch');
      expect(sent[2]['refer'], 'home');
      expect(sent.every((item) => item['action'] == 'lifecycle'), isTrue);
      expect(sent.every((item) => (item['clock'] as int) >= 0), isTrue);
    },
  );

  test('restores bounded unsent batches and preserves ad context', () async {
    final offline = AppReporting(
      preferences,
      (_) async => throw StateError('Offline'),
    );
    addTearDown(offline.dispose);
    offline.start();
    offline.pageEntered(ReportingPage.episodeUnlock);
    for (var request = 0; request < 230; request++) {
      offline.adEvent('MixBidding', 'show', {
        'scene': 'drama',
        'session': 'request-$request',
        'winAd': 'bidingRewardAd',
        'unexpected': 'Discarded',
      });
    }
    offline.lifecycleChanged(AppLifecycleState.paused);
    await offline.flush();
    await offline.settle();
    offline.dispose();

    final sent = <Map<String, Object?>>[];
    final restored = AppReporting(preferences, (batch) async {
      expect(batch.length, inInclusiveRange(1, 10));
      sent.addAll(batch);
    });
    addTearDown(restored.dispose);
    restored.start();
    await restored.flush();

    expect(sent.length, 200);
    expect(sent.where((item) => item['event'] == 'enterBack'), hasLength(1));
    expect(sent.where((item) => item['event'] == 'terminate'), isEmpty);
    final ads = sent.where((item) => item['event'] == 'MixBidding');
    expect(ads.last['page'], 'episode_unlock');
    expect(ads.last['refer'], 'launch');
    expect(ads.last['context'], {
      'scene': 'drama',
      'session': 'request-229',
      'winAd': 'bidingRewardAd',
    });
  });

  test(
    'queued feedback survives offline restart and telemetry pressure',
    () async {
      final feedbackAttempt = Completer<void>();
      final offline = AppReporting(preferences, (batch) async {
        if (!feedbackAttempt.isCompleted &&
            batch.any((item) => item['event'] == 'feedbackContent')) {
          feedbackAttempt.complete();
        }
        throw StateError('Offline');
      });
      addTearDown(offline.dispose);
      offline.start();
      await offline.flush();
      offline.pageEntered(ReportingPage.settings);
      offline.pageEntered(ReportingPage.feedback);

      expect(offline.submitFeedback(topic: ' ', content: 'A comment'), isFalse);
      expect(
        offline.submitFeedback(topic: 'general', content: ' \n '),
        isFalse,
      );
      offline.adEvent('feedbackContent', 'show', {'scene': 'ignore'});
      expect(
        offline.submitFeedback(
          topic: ' playback ',
          content: ' Player paused.\nAfter switching episodes. ',
          email: ' viewer@example.test ',
        ),
        isTrue,
      );
      await feedbackAttempt.future.timeout(const Duration(seconds: 2));
      expect(
        offline.submitFeedback(topic: 'general', content: 'Thanks', email: ' '),
        isTrue,
      );

      for (var index = 0; index < 230; index++) {
        offline.adEvent('MixBidding', 'show', {'session': 'request-$index'});
      }
      await offline.flush();
      await offline.settle();
      offline.dispose();
      await preferences.reload();

      final sent = <Map<String, Object?>>[];
      final restored = AppReporting(preferences, (batch) async {
        sent.addAll(batch);
      });
      addTearDown(restored.dispose);
      restored.start();
      await restored.flush();

      expect(sent, hasLength(200));
      final feedback = sent.where((item) => item['event'] == 'feedbackContent');
      expect(feedback.map((item) => item['action']), ['click', 'click']);
      expect(feedback.map((item) => item['page']), ['feedback', 'feedback']);
      expect(feedback.map((item) => item['refer']), ['settings', 'settings']);
      expect(feedback.map((item) => item['context']), [
        {
          'topic': 'playback',
          'content': 'Player paused.\nAfter switching episodes.',
          'email': 'viewer@example.test',
        },
        {'topic': 'general', 'content': 'Thanks'},
      ]);
    },
  );

  test(
    'a full feedback queue rejects new work and retains accepted messages',
    () async {
      final offline = AppReporting(
        preferences,
        (_) async => throw StateError('Offline'),
      );
      addTearDown(offline.dispose);
      offline.start();
      for (var index = 0; index < 200; index++) {
        expect(
          offline.submitFeedback(topic: 'general', content: 'Feedback $index'),
          isTrue,
        );
      }
      expect(
        offline.submitFeedback(topic: 'general', content: 'Overflow'),
        isFalse,
      );
      offline.adEvent('MixBidding', 'show', {'scene': 'drama'});
      offline.lifecycleChanged(AppLifecycleState.paused);
      await offline.flush();
      await offline.settle();

      final queued =
          jsonDecode(preferences.getString('storyframe.reporting.v1')!) as List;
      expect(
        queued.map((item) => item['event']),
        everyElement('feedbackContent'),
      );
      expect(queued.map((item) => item['context']['content']), [
        for (var index = 0; index < 200; index++) 'Feedback $index',
      ]);
    },
  );
}
