import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/game/app_language.dart';
import 'package:subway_surf_flutter/l10n/app_localizations.dart';

void main() {
  Map<String, String> texts(AppLanguage language) {
    final file = File('lib/l10n/app_${language.name}.arb');
    final data = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    return {
      for (final MapEntry(:key, :value) in data.entries)
        if (!key.startsWith('@')) key: value as String,
    };
  }

  test("har bir matn uchala tilda bor", () {
    expect(
      {for (final l in AppLocalizations.supportedLocales) l.languageCode},
      {for (final l in AppLanguage.values) l.name},
    );
    final keys = texts(AppLanguage.uz).keys.toSet();
    for (final language in AppLanguage.values) {
      final translated = texts(language);
      expect(translated.keys.toSet(), keys, reason: language.name);
      expect(translated.values.where((text) => text.trim().isEmpty), isEmpty);
    }
  });

  test("ruscha matnda lotin harfi qolib ketmagan", () {
    final latin = RegExp('[A-Za-z]');
    for (final MapEntry(:key, :value) in texts(AppLanguage.ru).entries) {
      final visible = value.replaceAll(RegExp(r'\{\w+\}'), '');
      expect(visible, isNot(matches(latin)), reason: key);
    }
  });
}
