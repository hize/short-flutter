import 'dart:ui';

import 'ndp.dart';

enum AppTab { discover, watch, rewards, profile }

class StartupConfiguration {
  const StartupConfiguration._({
    this.tabs = const [AppTab.discover, AppTab.watch, AppTab.profile],
    this.initialTab = AppTab.discover,
    this.navigationBackground,
    this.rewardedPlacement,
    this.interstitialPlacement,
  });

  factory StartupConfiguration.fromJson(Map<String, dynamic> json) {
    final preferred = json['tabsV2'];
    final rows = preferred is List && preferred.isNotEmpty
        ? preferred
        : json['tabs'];
    final tabs = <AppTab>[];
    final backgrounds = <Color?>{};
    AppTab? initialTab;
    if (rows is List) {
      for (final row in rows.whereType<Map<Object?, Object?>>()) {
        if (row['enabled'] == false || row['visible'] == false) continue;
        final tab = _tab(_text(row['key']) ?? _text(row['type']));
        if (tab == null || tabs.contains(tab)) continue;
        tabs.add(tab);
        if (row['isDefault'] == true) initialTab ??= tab;
        backgrounds.add(_color(row['bottomTabColor']));
      }
    }

    return StartupConfiguration._(
      tabs: tabs.isEmpty ? defaults.tabs : List.unmodifiable(tabs),
      initialTab:
          initialTab ?? (tabs.isEmpty ? defaults.initialTab : tabs.first),
      navigationBackground: backgrounds.length == 1 ? backgrounds.single : null,
      rewardedPlacement: _text(json['mRewardAd']),
      interstitialPlacement: _text(json['intstAsReward']),
    );
  }

  static const defaults = StartupConfiguration._();

  final List<AppTab> tabs;
  final AppTab initialTab;
  final Color? navigationBackground;
  final String? rewardedPlacement;
  final String? interstitialPlacement;

  static Future<StartupConfiguration> load(NdpClient client) async {
    try {
      return StartupConfiguration.fromJson(
        await client.get('/overseas/configs/public', const {}),
      );
    } catch (_) {
      return defaults;
    }
  }

  static AppTab? _tab(String? value) => switch (value?.toLowerCase()) {
    'discover' ||
    'home' ||
    'homev2' ||
    'ttdrama' ||
    'dramav5' => AppTab.discover,
    'watch' ||
    'recommend' ||
    'recommendv2' ||
    'dramafeed' ||
    'dramafeedv4' => AppTab.watch,
    'profile' || 'my' || 'myv2' || 'chatmy' => AppTab.profile,
    'task' => AppTab.rewards,
    _ => null,
  };

  static String? _text(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static Color? _color(Object? value) {
    if (value is! String || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(value)) {
      return null;
    }
    return Color(0xff000000 | int.parse(value.substring(1), radix: 16));
  }
}
