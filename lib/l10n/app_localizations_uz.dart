// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Uzbek (`uz`).
class AppLocalizationsUz extends AppLocalizations {
  AppLocalizationsUz([String locale = 'uz']) : super(locale);

  @override
  String get startGame => 'O\'yinni boshlash';

  @override
  String get tapToStart => 'Boshlash uchun ekranni bosing';

  @override
  String get controlLane => 'yo\'lak';

  @override
  String get controlJump => 'sakrash';

  @override
  String get controlSlide => 'sirpanish';

  @override
  String get record => 'Rekord';

  @override
  String meters(int count) {
    return '$count m';
  }

  @override
  String get chooseCharacter => 'Personaj tanlash';

  @override
  String get chooseCity => 'Shahar tanlash';

  @override
  String get choose => 'Tanlash';

  @override
  String get settings => 'Sozlamalar';

  @override
  String get sound => 'Ovoz';

  @override
  String get language => 'Til';

  @override
  String get done => 'Tayyor';

  @override
  String get pause => 'Pauza';

  @override
  String get pauseGame => 'Pauza qilish';

  @override
  String get resume => 'Davom etish';

  @override
  String get restart => 'Boshidan boshlash';

  @override
  String get home => 'Bosh oyna';

  @override
  String get newRecord => 'Yangi rekord!';

  @override
  String get caught => 'Mirshab tutdi!';

  @override
  String get coinsCollected => 'Yig\'ilgan coin';

  @override
  String get distance => 'Masofa';

  @override
  String get coinsTotal => 'Jami coin';

  @override
  String get runAgain => 'Yana yugurish';

  @override
  String get loadFailed => 'O\'yinni yuklab bo\'lmadi:';

  @override
  String get chaqqonName => 'Chaqqon';

  @override
  String get chaqqonSpecies => 'Qo\'shoyoq';

  @override
  String get chaqqonAbout => 'Cho\'lning eng epchil sakrovchisi';

  @override
  String get zarinaName => 'Zarina';

  @override
  String get zarinaSpecies => 'Tulki';

  @override
  String get zarinaAbout => 'Atlas ko\'ylakli ayyor tulki';

  @override
  String get toshvoyName => 'Toshvoy';

  @override
  String get toshvoySpecies => 'Toshbaqa';

  @override
  String get toshvoyAbout => 'Kosasi koshinli gumbazga teng';

  @override
  String get karvonName => 'Karvon yo\'li';

  @override
  String get karvonSeason => 'Yoz';

  @override
  String get karvonAbout => 'Qumli ko\'cha va moviy gumbazlar';

  @override
  String get qorliName => 'Qorli ko\'cha';

  @override
  String get qorliSeason => 'Qish';

  @override
  String get qorliAbout => 'Karvon yo\'liga qalin qor yog\'gan kun';

  @override
  String get gulobodName => 'Gulobod';

  @override
  String get gulobodSeason => 'Bahor';

  @override
  String get gulobodAbout => 'Bog\'lari gullagan yashil shahar';
}
