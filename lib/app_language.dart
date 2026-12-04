import 'dart:ui';

enum AppLanguage {
  english(Locale('en'), 'English'),
  spanish(Locale('es'), 'Español'),
  portuguese(Locale('pt', 'BR'), 'Português (Brasil)'),
  turkish(Locale('tr', 'TR'), 'Türkçe');

  const AppLanguage(this.locale, this.nativeName);

  final Locale locale;
  final String nativeName;

  String get code => locale.languageCode;

  static AppLanguage? fromCode(Object? code) =>
      values.where((language) => language.code == code).firstOrNull;
}
