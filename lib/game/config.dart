import 'dart:math' as math;

/// O'yin balansi: barcha sozlanadigan raqamlar shu yerda.
///
/// Birliklar: metr va soniya.
abstract final class GameConfig {
  // Yo'laklar
  static const int laneCount = 3;
  static const double laneWidth = 2.1;
  static const double laneChangeSpeed = 13.5;

  // Tezlik
  static const double startSpeed = 11;
  static const double cruiseSpeed = 24;
  static const double acceleration = 0.11;

  /// [cruiseSpeed] dan keyin tezlik sekinroq, [maxSpeed] gacha oshadi.
  static const double maxSpeed = 30;
  static const double lateAcceleration = 0.03;

  // Sakrash va sirpanish
  static const double gravity = 34;
  static const double jumpHeight = 1.95;
  static final double jumpVelocity = math.sqrt(2 * gravity * jumpHeight);
  static const double slideDuration = 0.68;
  static const double fastFallSpeed = 22;

  /// Yerga tushishdan sal oldin berilgan buyruq shu vaqtgacha eslab qolinadi.
  static const double inputBuffer = 0.16;

  // Qahramon o'lchami
  static const double heroHalfWidth = 0.38;
  static const double heroHalfDepth = 0.32;
  static const double heroHeight = 1.45;
  static const double heroSlideHeight = 0.7;

  // Yonboshdan urilish
  static const double stumbleWindow = 3.5;

  /// Qoqilgandan keyin shu vaqt ichida yana yonboshdan urilish kechiriladi.
  static const double stumbleGrace = 0.45;

  // Mirshab (qahramon ortidagi masofalar)
  static const double chaserStartGap = 6.5;
  static const double chaserCloseGap = 2.15;
  static const double chaserFarGap = 8;
  static const double chaserHiddenGap = 7.5;
  static const double chaserCatchGap = 0.9;
  static const double chaserStartSide = -1.5;
  static const double chaserSide = 0.68;

  /// Ravoq ichida mirshab devorga tegmasligi uchun torroq yuradi.
  static const double chaserTightSide = 0.4;
  static const double chaserIntroTime = 3;

  /// Mirshab to'siqqa shuncha soniya qolganda sakraydi yoki sirpanadi. Qisqa:
  /// bu paytda qahramon to'siqdan qanday o'tishi aniq bo'lib qolgan.
  static const double chaserReaction = 0.18;

  /// Gilamdan o'tgach shuncha soniyadan keyin turadi.
  static const double chaserRise = 0.18;

  // Coin
  static const double coinSpacing = 1.7;
  static const double coinBaseHeight = 0.75;
  static const double coinReachX = 0.85;
  static const double coinReachZ = 0.75;
  static const double coinReachY = 0.95;

  // Qarshidan keladigan ot-arava
  /// Qahramon 1 m yugurganda arava unga qarab shuncha metr yuradi.
  static const double carriagePace = 0.55;

  /// Uchrashuv nuqtasiga shuncha qolganda arava joyidan qo'zg'aladi.
  static const double carriageWake = 75;
  static const double firstCarriage = 120;

  // Arkali darvoza va tunnel
  /// Yo'laklar orasidagi ustunning yarim eni.
  static const double pierHalfWidth = 0.16;
  static const double firstPassage = 170;

  /// Ikki arka orasidagi eng kam masofa: boshida va yo'l oxirida.
  static const double passageSpacing = 130;
  static const double latePassageSpacing = 100;

  // Yo'l generatsiyasi
  static const double firstRowDistance = 42;
  static const double spawnAhead = 125;
  static const double keepBehind = 14;

  /// Uzoq yugurganlar uchun: shu masofadan [lateSpan] metr davomida arava va
  /// tunnellar ko'payadi, qatorlar zichlashadi.
  static const double lateStart = 2000;
  static const double lateSpan = 5500;

  /// Lane indeksi (0 chap, 1 o'rta, 2 o'ng) uchun x koordinata.
  static double laneX(int lane) => (lane - 1) * laneWidth;
}
