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
Level fuelLphLevel(double? v) => plainLevel(v);

/// Leitura sem faixa boa ou ruim: só diz se há valor.
Level plainLevel(double? v) => v == null ? Level.muted : Level.accent;

const rpmHigh = 5500.0;
Level rpmLevel(double? v) => v != null && v > rpmHigh ? Level.bad : plainLevel(v);

/// Sonda depois do catalisador: estável no meio da faixa quando ele está bom.
Level o2PostLevel(double? v) => v == null
    ? Level.muted
    : (v > 0.3 && v < 0.8)
        ? Level.ok
        : Level.warn;

/// PID 03; abaixo de zero = ainda não lido.
Level fuelLoopLevel(int v) => v < 0
    ? Level.muted
    : v == 2
        ? Level.ok
        : v >= 8
            ? Level.bad
            : Level.warn;

Level fuelTankLevel(double? pct) => pct == null
    ? Level.muted
    : pct < 15
        ? Level.warn
        : Level.ok;

Level coolantLevel(double? c) => c == null
    ? Level.muted
    : c > alertCoolantC
        ? Level.bad
        : c < 70
            ? Level.accent
            : Level.ok;

Level oilLevel(double? c) => c == null
    ? Level.muted
    : c > 130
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
