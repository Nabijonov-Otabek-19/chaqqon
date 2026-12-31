import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subway_surf_flutter/game/app_language.dart';
import 'package:subway_surf_flutter/game/character.dart';
import 'package:subway_surf_flutter/game/city.dart';
import 'package:subway_surf_flutter/game/progress_store.dart';

void main() {
  test("tanlangan personaj, shahar, coin va rekord saqlanadi", () async {
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load();
    expect(store.character, CharacterKind.chaqqon);

    expect(store.city, CityKind.karvon);

    store.character = CharacterKind.toshvoy;
    store.city = CityKind.gulobod;
    expect(store.saveRun(coins: 7, distance: 120), isTrue);
    expect(store.saveRun(coins: 3, distance: 80), isFalse);

    final reopened = await ProgressStore.load();
    expect(reopened.character, CharacterKind.toshvoy);
    expect(reopened.city, CityKind.gulobod);
    expect(reopened.totalCoins, 10);
    expect(reopened.bestDistance, 120);
  });

  test("ovoz holati saqlanadi, boshida yoniq", () async {
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load();
    expect(store.soundOn, isTrue);

    store.soundOn = false;
    expect((await ProgressStore.load()).soundOn, isFalse);
  });

  test("til saqlanadi, birinchi ochilishda telefon tili olinadi", () async {
    SharedPreferences.setMockInitialValues({});
    final store = await ProgressStore.load();
    expect(store.language, isNull);
    expect(AppLanguage.forDevice(['de', 'ru', 'en']), AppLanguage.ru);
    expect(AppLanguage.forDevice(['de']), AppLanguage.uz);

    store.language = AppLanguage.en;
    expect((await ProgressStore.load()).language, AppLanguage.en);
  });

  test("noma'lum personaj nomi standart qahramonga qaytadi", () {
    expect(CharacterKind.fromName('yoq'), CharacterKind.chaqqon);
    expect(CityKind.fromName(null), CityKind.karvon);
  });
}
