/// O'yinchi tanlay oladigan shaharlar.
///
/// Faqat ko'rinishi farq qiladi: to'siqlar, tezlik va coinlar bir xil.
enum CityKind {
  /// Yozgi qumli ko'cha.
  karvon,

  /// O'sha ko'chaning qishki, qorli manzarasi.
  qorli,

  /// Bahorgi yashil shahar.
  gulobod;

  static CityKind fromName(String? name) => values.firstWhere(
    (kind) => kind.name == name,
    orElse: () => CityKind.karvon,
  );
}
