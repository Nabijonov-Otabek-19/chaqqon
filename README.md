# Chaqqon: Karvon yo'li

Flutter'da yozilgan original 3 yo'lakli 3D runner. Xarita: Buxoro va Samarqand
ruhidagi bozor ko'chasi. Uch qahramon bor: qo'shoyoq Chaqqon, tulki Zarina,
toshbaqa Toshvoy. Ularni mirshab (tungi soqchi bo'rsiq) quvadi: qoqilsangiz
yaqinlashadi, urilsangiz tutadi. Introda qahramon
mevali aravadan olma o'g'irlab yeydi, ekran bosilsa quvish boshlanadi. Intro
pastidagi tugmalar: personaj tanlash, shahar tanlash va sozlamalar (ovoz, til). Shaharlar: Karvon yo'li (yoz), Qorli ko'cha (qish), Gulobod
(bahor). Ular faqat ko'rinishi bilan farq qiladi, qiyinligi bir xil.

## Ishga tushirish

```bash
flutter run
```

Flutter 3.47.6+ kerak. Flutter GPU iOS, Android va macOS'da yoqilgan.
Unumdorlikni `flutter run --profile` bilan, haqiqiy telefonda o'lchang.

## Boshqaruv

| Harakat | Telefon | Klaviatura |
| --- | --- | --- |
| Yo'lak almashtirish | chapga / o'ngga surish | ← → |
| Sakrash (yashiklar) | tepaga surish | ↑ |
| Sirpanish (gilamlar) | pastga surish | ↓ |
| Pauza | pauza tugmasi | Esc |

## Tuzilishi

- `lib/game/`: o'yin va quvish mantig'i (sof Dart), balans raqamlari `config.dart` da
- `lib/scene/`: 3D modellar (`character_models.dart` da personajlar), xarita va kamera (`flutter_scene`)
- `lib/flame/`: o'yin sikli, swipe boshqaruvi va HUD (`flame`)
- `lib/audio/`: effektlar (`flutter_scene_soloud`), musiqa (`flame_audio`)
- `lib/l10n/app_*.arb`: o'zbekcha, ruscha va inglizcha matnlar. O'zgartirgach `flutter gen-l10n`.
  Yangi til: yangi `.arb` fayl, `app_language.dart` ga bir qator va iOS `Info.plist` dagi ro'yxat
- `lib/ui/`: intro, personaj va shahar tanlash, sozlamalar, pauza va natija oynalari
- `lib/scene/sculpt.dart`: personajlar tanasini yaxlit, choksiz shaklga aylantiradi
- `lib/scene/character_rig.dart`: skelet, mimika va barcha harakatlar
- `lib/scene/city_theme.dart`: har shaharning ranglari, osmoni va yorug'ligi;
  bezaklar `winter_models.dart` va `spring_models.dart` da, qor va yaproqlar `weather.dart` da
- `tool/generate_ground.py`: qum, qor va maysa teksturalarini yaratadi (`assets/textures/`)
- `tool/generate_audio.py`: barcha ovozlarni noldan sintez qiladi
