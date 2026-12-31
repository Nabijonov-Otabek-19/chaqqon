// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get startGame => 'Start the game';

  @override
  String get tapToStart => 'Tap to start';

  @override
  String get controlLane => 'lane';

  @override
  String get controlJump => 'jump';

  @override
  String get controlSlide => 'slide';

  @override
  String get record => 'Best';

  @override
  String meters(int count) {
    return '$count m';
  }

  @override
  String get chooseCharacter => 'Choose a character';

  @override
  String get chooseCity => 'Choose a city';

  @override
  String get choose => 'Choose';

  @override
  String get settings => 'Settings';

  @override
  String get sound => 'Sound';

  @override
  String get language => 'Language';

  @override
  String get done => 'Done';

  @override
  String get pause => 'Paused';

  @override
  String get pauseGame => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get restart => 'Restart';

  @override
  String get home => 'Home';

  @override
  String get newRecord => 'New record!';

  @override
  String get caught => 'You got caught!';

  @override
  String get coinsCollected => 'Coins collected';

  @override
  String get distance => 'Distance';

  @override
  String get coinsTotal => 'Total coins';

  @override
  String get runAgain => 'Run again';

  @override
  String get loadFailed => 'The game could not be loaded:';

  @override
  String get chaqqonName => 'Chaqqon';

  @override
  String get chaqqonSpecies => 'Jerboa';

  @override
  String get chaqqonAbout => 'The nimblest jumper in the desert';

  @override
  String get zarinaName => 'Zarina';

  @override
  String get zarinaSpecies => 'Fox';

  @override
  String get zarinaAbout => 'A sly fox in an atlas silk dress';

  @override
  String get toshvoyName => 'Toshvoy';

  @override
  String get toshvoySpecies => 'Tortoise';

  @override
  String get toshvoyAbout => 'His shell is like a tiled dome';

  @override
  String get karvonName => 'Caravan Road';

  @override
  String get karvonSeason => 'Summer';

  @override
  String get karvonAbout => 'A sandy street and blue domes';

  @override
  String get qorliName => 'Snowy Street';

  @override
  String get qorliSeason => 'Winter';

  @override
  String get qorliAbout => 'The day deep snow fell on Caravan Road';

  @override
  String get gulobodName => 'Gulobod';

  @override
  String get gulobodSeason => 'Spring';

  @override
  String get gulobodAbout => 'A green city of blooming gardens';
}
