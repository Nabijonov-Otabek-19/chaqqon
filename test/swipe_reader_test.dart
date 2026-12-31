import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/game/swipe_reader.dart';

/// Barmoqni [steps] bo'lakda suradi va chiqqan surishlarni qaytaradi.
List<SwipeDirection> drag(
  SwipeReader reader,
  double dx,
  double dy, {
  int steps = 20,
}) => [for (var i = 0; i < steps; i++) ?reader.move(dx / steps, dy / steps)];

void main() {
  late SwipeReader reader;
  setUp(() => reader = SwipeReader()..start());

  test("uzun surish bitta bo'lib qoladi", () {
    expect(drag(reader, 240, 20), [SwipeDirection.right]);
  });

  test("juda qisqa siljish surish emas", () {
    expect(drag(reader, 12, 12), isEmpty);
  });

  test("barmoq ko'tarilmasdan ikkinchi surish ishlaydi", () {
    expect(drag(reader, -80, 0), [SwipeDirection.left]);
    expect(drag(reader, 0, -80), [SwipeDirection.up]);
    expect(drag(reader, 90, 0), [SwipeDirection.right]);
  });

  test("yoy bo'lib tugagan surish ortiqcha sakrash bermaydi", () {
    expect(drag(reader, 90, -10), [SwipeDirection.right]);
    expect(drag(reader, 45, -40), isEmpty);
  });

  test("har teginish yangidan boshlanadi", () {
    expect(drag(reader, 60, 0), [SwipeDirection.right]);
    reader.start();
    expect(drag(reader, 60, 0), [SwipeDirection.right]);
  });
}
