import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:subway_surf_flutter/game/config.dart';
import 'package:subway_surf_flutter/scene/camera_path.dart';

void main() {
  test("introdan yugurishga o'tishda kamera ko'chada, qahramon kadrda", () {
    // 66 daraja vertikal ko'rish burchagi, tik telefon ekrani (9:19.5).
    final halfWidth = math.atan(math.tan(33 * math.pi / 180) * 9 / 19.5);
    for (final chase in [0.0, 1.0]) {
      for (final select in [0.0, 1.0]) {
        for (var i = 0; i <= 100; i++) {
          final run = i / 100;
          final view = CameraPath.at(run: run, select: select, chase: chase);
          // Rasta soyabonlari markazdan 4.05 m da boshlanadi. O'yinchi shu
          // payt yon yo'lakka o'tsa, kamera yana 0.72 yo'lak eni suriladi.
          final shifted = view.position.x.abs() + GameConfig.laneWidth * 0.72;
          if (select == 0) {
            expect(shifted, lessThan(3.8), reason: 'run $run');
          }
          expect(view.position.x.abs(), lessThan(3.5), reason: 'run $run');
          expect(view.position.xz.length, greaterThan(2), reason: 'run $run');

          final forward = (view.target - view.position).xz;
          final hero = -view.position.xz;
          final angle = forward.angleTo(hero);
          expect(angle, lessThan(halfWidth), reason: 'run $run');
        }
      }
    }
  });
}
