import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import 'character.dart';
import 'city.dart';

/// Jami coinlar, rekord, tanlangan qahramon, shahar, til va ovozni saqlaydi.
class ProgressStore {
  ProgressStore._(this._prefs);

  static const _coinsKey = 'total_coins';
  static const _bestKey = 'best_distance';
  static const _characterKey = 'character';
  static const _cityKey = 'city';
  static const _languageKey = 'language';
  static const _soundKey = 'sound_on';

  final SharedPreferences _prefs;

  static Future<ProgressStore> load() async =>
      ProgressStore._(await SharedPreferences.getInstance());

  int get totalCoins => _prefs.getInt(_coinsKey) ?? 0;
  int get bestDistance => _prefs.getInt(_bestKey) ?? 0;

  CharacterKind get character =>
      CharacterKind.fromName(_prefs.getString(_characterKey));
  set character(CharacterKind kind) =>
      _prefs.setString(_characterKey, kind.name);

  CityKind get city => CityKind.fromName(_prefs.getString(_cityKey));
  set city(CityKind kind) => _prefs.setString(_cityKey, kind.name);

  /// O'yinchi hali til tanlamagan bo'lsa null.
  AppLanguage? get language =>
      AppLanguage.fromName(_prefs.getString(_languageKey));
  set language(AppLanguage? value) => value == null
      ? _prefs.remove(_languageKey)
      : _prefs.setString(_languageKey, value.name);

  bool get soundOn => _prefs.getBool(_soundKey) ?? true;
  set soundOn(bool value) => _prefs.setBool(_soundKey, value);

  /// Yugurish natijasini qo'shadi. Yangi rekord bo'lsa true qaytaradi.
  bool saveRun({required int coins, required int distance}) {
    _prefs.setInt(_coinsKey, totalCoins + coins);
    final isBest = distance > bestDistance;
    if (isBest) _prefs.setInt(_bestKey, distance);
    return isBest;
  }
}
