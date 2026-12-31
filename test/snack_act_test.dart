import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/scene/snack_act.dart';

void main() {
  test("meva olinadi, tishlanadi, o'zagi tashlanadi va takrorlanadi", () {
    final act = SnackAct();
    for (var round = 0; round < 2; round++) {
      final stages = <SnackStage>[];
      final tossed = <SnackStage>[];
      for (var i = 0; i < (SnackAct.cycle * 60).round(); i++) {
        act.update(1 / 60, active: true);
        if (stages.isEmpty || stages.last != act.stage) stages.add(act.stage);
        final item = act.takeTossed();
        if (item != null) tossed.add(item);
      }
      expect(stages, [
        SnackStage.none,
        SnackStage.whole,
        SnackStage.bitten,
        SnackStage.core,
        SnackStage.none,
      ]);
      expect(tossed, [SnackStage.core]);
    }
  });

  test("o'yin boshlansa, qo'ldagi meva tushadi va harakat to'xtaydi", () {
    final act = SnackAct();
    while (act.stage != SnackStage.whole) {
      act.update(1 / 60, active: true);
    }
    act.update(1 / 60, active: false);
    expect(act.takeTossed(), SnackStage.whole);
    expect(act.takeTossed(), isNull);
    for (var i = 0; i < 60; i++) {
      act.update(1 / 60, active: false);
    }
    expect(act.weight, lessThan(0.01));
    expect(act.arm, lessThan(0.01));
  });
}
