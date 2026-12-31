/// O'yinchi tanlay oladigan qahramonlar.
enum CharacterKind {
  /// Qo'shoyoq.
  chaqqon,

  /// Tulki.
  zarina,

  /// Toshbaqa.
  toshvoy;

  static CharacterKind fromName(String? name) => values.firstWhere(
    (kind) => kind.name == name,
    orElse: () => CharacterKind.chaqqon,
  );
}
