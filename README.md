# Chaqqon: Karvon yo'li

Flutter'da yozilgan original 3 yo'lakli 3D runner. Xarita: Buxoro va Samarqand
ruhidagi bozor ko'chasi. Uch qahramon bor: qo'shoyoq Chaqqon, tulki Zarina,
toshbaqa Toshvoy. Ularni mirshab (tungi soqchi bo'rsiq) quvadi: qoqilsangiz
yaqinlashadi, urilsangiz tutadi. Yo'lda qarshidan ot-aravalar chopib keladi,
koshinkor darvozalar va gumbazli toqilar (tunnellar) uchraydi: arka ostida yo'lak
almashtirilsa, qahramon ustunga urilib qoqiladi. Introda qahramon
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

Barmoqni ekrandan uzmasdan ketma-ket bir nechta harakat qilish mumkin. Pauzadan
keyin o'yin 3-2-1 sanog'i bilan davom etadi.

## Tuzilishi

- `lib/game/`: o'yin va quvish mantig'i (sof Dart), balans raqamlari `config.dart` da
- `lib/scene/`: 3D modellar (`character_models.dart` da personajlar), xarita va kamera (`flutter_scene`)
- `lib/game/swipe_reader.dart`: barmoq harakatini yo'nalishlarga ajratadi
- `lib/flame/`: o'yin sikli, boshqaruv va HUD (`flame`)
- `lib/audio/`: effektlar (`flutter_scene_soloud`), musiqa (`flame_audio`)
- `lib/l10n/app_*.arb`: o'zbekcha, ruscha va inglizcha matnlar. O'zgartirgach `flutter gen-l10n`.
  Yangi til: yangi `.arb` fayl, `app_language.dart` ga bir qator va iOS `Info.plist` dagi ro'yxat
- `lib/ui/`: intro, personaj va shahar tanlash, sozlamalar, pauza va natija oynalari
- `lib/scene/sculpt.dart`: personajlar tanasini yaxlit, choksiz shaklga aylantiradi
- `lib/scene/character_rig.dart`: skelet, mimika va barcha harakatlar
- `lib/scene/carriage.dart`: ot-arava modeli va otning chopishi. O'rni vaqtga emas,
  qahramon bosib o'tgan masofaga bog'liq (`Obstacle.frontAt`)
- `lib/scene/passage_models.dart`: arkali darvoza va toqi. Kamera ular ostida pastga
  tushadi (`camera_path.dart`)
- `lib/scene/model_part.dart`: og'ir modellarning yengil ko'rinishlari. Soya doim
  yengilini, uzoqdagi ko'cha esa masofaga qarab yengilrog'ini chizadi
- `lib/scene/city_theme.dart`: har shaharning ranglari, osmoni va yorug'ligi;
  bezaklar `winter_models.dart` va `spring_models.dart` da, qor va yaproqlar `weather.dart` da
- `tool/generate_ground.py`: qum, qor va maysa teksturalarini yaratadi (`assets/textures/`)
- `tool/generate_audio.py`: barcha ovozlarni noldan sintez qiladi
- `tool/promo/make.sh`: reklama videosini (`promo/chaqqon_cinematic.mp4`) o'yin
  modellaridan suratga oladi. Sahnalar `trailer.dart` da, ovozi `soundtrack.py` da,
  siqish va ulash `movie.swift` da (faqat macOS, 3-4 daqiqa)
