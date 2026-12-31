# Chaqqon: ish qoidalari

O'yin tavsifi va papkalar tuzilishi: [README.md](README.md). Bu yerda faqat
koddan ko'rinmaydigan kelishuvlar.

## Kelishuvlar

- Foydalanuvchi bilan o'zbekcha gaplashiladi. Koddagi izohlar ham o'zbekcha.
- O'yin Subway Surfers janrida, lekin original: nom, personaj, xarita, musiqa va
  ovozlar o'zimizniki, boshqa o'yindan olinmaydi. Muhit: tarixiy O'zbekiston.
- Sahnaga so'ralmagan personaj yoki narsa qo'shilmaydi. Arava ortidagi sotuvchi
  shu sabab olib tashlangan.
- O'yin qadam-baqadam quriladi. Market va boshqa bo'limlar foydalanuvchi
  so'raganda qo'shiladi.
- Shaharlar faqat ko'rinishi bilan farq qiladi: tezlik, to'siq va coin qoidasi bir xil.

## Texnik eslatmalar

- `lib/game/` sof Dart: Flutter, Flame yoki 3D import qilinmaydi (saqlash uchun
  `shared_preferences` bundan mustasno).
- Koordinatalar: oldinga -Z. Qahramon z=0 da turadi, dunyo unga qarab suriladi.
- Modellar kodda yasaladi (`mesh_kit.dart`, `sculpt.dart`), tashqi 3D fayl yo'q.
- Ko'cha bo'lagi 24 m. Yer balandligi funksiyalari shu uzunlikda davriy bo'lishi
  kerak, aks holda bo'laklar orasida chok ko'rinadi (`sculpt_test.dart` tekshiradi).
- Yangi oyna: `GamePhase` ga holat, `RunnerGame` ga overlay nomi va ochish/yopish,
  `main.dart` dagi `overlayBuilderMap` ga widget. Pastdan chiqadigan oynalar uchun
  `BottomPanel`, tanlash uchun `ChoiceSheet` (`lib/ui/choice_sheet.dart`).
- Ekrandagi har bir matn uchala `.arb` faylga yoziladi, keyin `flutter gen-l10n`.
  `lib/l10n/app_localizations*.dart` qo'lda tahrirlanmaydi.
- Teksturalar va ovozlar `tool/` dagi skriptlardan chiqadi: rasm yoki wav emas,
  skript o'zgartiriladi.

## Tekshirish

```bash
dart format lib test
flutter analyze
flutter test
flutter build ios --simulator --debug
```

- Ko'rinishga tegadigan har o'zgarish simulatorda ko'riladi (iPhone 17,
  `com.example.subwaySurfFlutter`), matn o'zgarsa uchala tilda.
- Simulatorda foydalanuvchining coin va rekordi bor. Sinovda yugurish ularni
  o'zgartiradi: avval qiymatini yozib oling, oxirida qaytaring, tanlangan
  personaj, shahar, til va ovozni ham.
- Saqlangan qiymatni o'zgartirish: ilovani to'xtating, keyin
  `xcrun simctl spawn <UDID> defaults write <ilova konteyneri>/Library/Preferences/com.example.subwaySurfFlutter flutter.<kalit> ...`.
  To'liq yo'l kerak: faqat bundle nomi bilan boshqa joyga yoziladi, plist faylni
  ustidan ko'chirish esa keshda qolib ketadi.

## Hali tekshirilmagan

- Haqiqiy telefondagi tezlik, ayniqsa detallari ko'p bahorgi shaharda.
- Android'da ishga tushirish.
- Ovozlarni quloq bilan eshitib tekshirish.
- `promo/chaqqon_promo.mp4` o'yinning eski ko'rinishini ko'rsatadi. Yangisi:
  `promo/chaqqon_cinematic.mp4`, o'yin ko'rinishi o'zgarsa `tool/promo/make.sh` bilan
  qayta chiqariladi.
