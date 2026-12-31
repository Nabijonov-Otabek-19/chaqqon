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
  static const double maxSpeed = 24;
  static const double acceleration = 0.11;

  // Sakrash va sirpanish
  static const double gravity = 34;
  static const double jumpHeight = 1.95;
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

  // Mirshab (qahramon ortidagi masofalar)
  static const double chaserStartGap = 6.5;
  static const double chaserCloseGap = 2.15;
  static const double chaserFarGap = 8;
  static const double chaserHiddenGap = 7.5;
  static const double chaserCatchGap = 0.9;
  static const double chaserStartSide = -1.5;
  static const double chaserSide = 0.68;
  static const double chaserIntroTime = 3;

  // Coin
  static const double coinSpacing = 1.7;
  static const double coinBaseHeight = 0.75;
  static const double coinReachX = 0.85;
  static const double coinReachZ = 0.75;
  static const double coinReachY = 0.95;

  // Yo'l generatsiyasi
  static const double firstRowDistance = 42;
  static const double spawnAhead = 125;
  static const double keepBehind = 14;

  /// Lane indeksi (0 chap, 1 o'rta, 2 o'ng) uchun x koordinata.
  static double laneX(int lane) => (lane - 1) * laneWidth;
}
