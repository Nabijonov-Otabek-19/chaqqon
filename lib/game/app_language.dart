/// O'yin tillari. Tarjimalar `lib/l10n/app_*.arb` fayllarida.
enum AppLanguage {
  uz("O'zbekcha"),
  ru('Русский'),
  en('English');

  const AppLanguage(this.title);

  /// Tilning o'z nomi: qaysi til tanlangan bo'lsa ham tarjima qilinmaydi.
  final String title;

  static AppLanguage? fromName(String? name) {
    for (final language in values) {
      if (language.name == name) return language;
    }
    return null;
  }

  /// Birinchi ochilishda: telefon tillaridan birinchi tanishi, bo'lmasa o'zbekcha.
  static AppLanguage forDevice(Iterable<String> codes) =>
      codes.map(fromName).nonNulls.firstOrNull ?? uz;
}
