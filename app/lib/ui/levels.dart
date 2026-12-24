import 'package:flutter/painting.dart';

import '../config.dart';
import 'theme.dart';

/// Faixa em que uma leitura está. Define a cor dela no celular e na tela do Android Auto.
enum Level {
  muted,
  accent,
  ok,
  warn,
  bad;

  Color get color => switch (this) {
        muted => Palette.muted,
        accent => Palette.accent,
        ok => Palette.ok,
        warn => Palette.warn,
        bad => Palette.bad,
      };
}

Level kmPerLLevel(double? v) => _higherIsBetter(v, 12, 8);
Level avgKmPerLLevel(double? v) => _higherIsBetter(v, 10, 7);
Level fuelLphLevel(double? v) => v == null ? Level.muted : Level.accent;

Level coolantLevel(double? c) => c == null
    ? Level.muted
    : c > alertCoolantC
        ? Level.bad
        : c < 70
            ? Level.accent
            : Level.ok;

Level batteryLevel(double? v) => v == null
    ? Level.muted
    : (v < alertBatteryV || v > 15.0)
        ? Level.bad
        : v < 13.2
            ? Level.warn
            : Level.ok;

Level trimLevel(double? pct) => pct == null
    ? Level.muted
    : pct.abs() < 8
        ? Level.ok
        : pct.abs() < 15
            ? Level.warn
            : Level.bad;

Level _higherIsBetter(double? v, double ok, double warn) => v == null
    ? Level.muted
    : v >= ok
        ? Level.ok
        : v >= warn
            ? Level.warn
            : Level.bad;
