// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get startGame => 'Начать игру';

  @override
  String get tapToStart => 'Нажмите на экран, чтобы начать';

  @override
  String get controlLane => 'полоса';

  @override
  String get controlJump => 'прыжок';

  @override
  String get controlSlide => 'подкат';

  @override
  String get record => 'Рекорд';

  @override
  String meters(int count) {
    return '$count м';
  }

  @override
  String get chooseCharacter => 'Выбор персонажа';

  @override
  String get chooseCity => 'Выбор города';

  @override
  String get choose => 'Выбрать';

  @override
  String get settings => 'Настройки';

  @override
  String get sound => 'Звук';

  @override
  String get language => 'Язык';

  @override
  String get done => 'Готово';

  @override
  String get pause => 'Пауза';

  @override
  String get pauseGame => 'Поставить на паузу';

  @override
  String get resume => 'Продолжить';

  @override
  String get restart => 'Начать заново';

  @override
  String get home => 'Главный экран';

  @override
  String get newRecord => 'Новый рекорд!';

  @override
  String get caught => 'Миршаб поймал!';

  @override
  String get coinsCollected => 'Собрано монет';

  @override
  String get distance => 'Дистанция';

  @override
  String get coinsTotal => 'Всего монет';

  @override
  String get runAgain => 'Бежать снова';

  @override
  String get loadFailed => 'Не удалось загрузить игру:';

  @override
  String get chaqqonName => 'Чаккон';

  @override
  String get chaqqonSpecies => 'Тушканчик';

  @override
  String get chaqqonAbout => 'Самый ловкий прыгун пустыни';

  @override
  String get zarinaName => 'Зарина';

  @override
  String get zarinaSpecies => 'Лиса';

  @override
  String get zarinaAbout => 'Хитрая лиса в атласном платье';

  @override
  String get toshvoyName => 'Тошвой';

  @override
  String get toshvoySpecies => 'Черепаха';

  @override
  String get toshvoyAbout => 'Его панцирь как изразцовый купол';

  @override
  String get karvonName => 'Путь каравана';

  @override
  String get karvonSeason => 'Лето';

  @override
  String get karvonAbout => 'Песчаная улица и голубые купола';

  @override
  String get qorliName => 'Снежный путь';

  @override
  String get qorliSeason => 'Зима';

  @override
  String get qorliAbout => 'Путь каравана под толстым слоем снега';

  @override
  String get gulobodName => 'Гулобод';

  @override
  String get gulobodSeason => 'Весна';

  @override
  String get gulobodAbout => 'Зелёный город цветущих садов';
}
