import 'dart:ui';

import 'ndp.dart';

enum AppTab { discover, watch, profile }

class StartupConfiguration {
  const StartupConfiguration._({
    this.tabs = AppTab.values,
    this.initialTab = AppTab.discover,
    this.tabColors = const {},
    this.rewardedPlacement,
    this.interstitialPlacement,
  });

  factory StartupConfiguration.fromJson(Map<String, dynamic> json) {
    final preferred = json['tabsV2'];
    final rows = preferred is List && preferred.isNotEmpty
        ? preferred
        : json['tabs'];
    final tabs = <AppTab>[];
    final colors = <AppTab, Color>{};
    AppTab? initialTab;
    if (rows is List) {
      for (final row in rows.whereType<Map<Object?, Object?>>()) {
        if (row['enabled'] == false || row['visible'] == false) continue;
        final tab = _tab(_text(row['key']) ?? _text(row['type']));
        if (tab == null || tabs.contains(tab)) continue;
        tabs.add(tab);
        if (row['isDefault'] == true) initialTab ??= tab;
        final color = _color(row['bottomTabColor']);
        if (color != null) colors[tab] = color;
      }
    }

    return StartupConfiguration._(
      tabs: tabs.isEmpty ? defaults.tabs : List.unmodifiable(tabs),
      initialTab:
          initialTab ?? (tabs.isEmpty ? defaults.initialTab : tabs.first),
      tabColors: Map.unmodifiable(colors),
      rewardedPlacement: _text(json['mRewardAd']),
      interstitialPlacement: _text(json['intstAsReward']),
    );
  }

  static const defaults = StartupConfiguration._();

  final List<AppTab> tabs;
  final AppTab initialTab;
  final Map<AppTab, Color> tabColors;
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
