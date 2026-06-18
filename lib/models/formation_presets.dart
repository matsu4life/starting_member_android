import 'lineup.dart';
import 'player.dart';

class FormationPresets {
  static List<Formation> forFormat(GameFormat format) {
    switch (format) {
      case GameFormat.eleven: return _eleven;
      case GameFormat.eight:  return _eight;
      case GameFormat.seven:  return _seven;
      case GameFormat.five:   return _five;
      case GameFormat.custom: return [];
    }
  }

  static List<Formation> get _eleven => [
    _make('4-3-3', GameFormat.eleven, [
      (Position.gk,  0.50, 0.92),
      (Position.lb,  0.15, 0.75), (Position.cb, 0.38, 0.75), (Position.cb, 0.62, 0.75), (Position.rb, 0.85, 0.75),
      (Position.cmf, 0.25, 0.55), (Position.cmf, 0.50, 0.50), (Position.cmf, 0.75, 0.55),
      (Position.lw,  0.15, 0.28), (Position.cf, 0.50, 0.20), (Position.rw, 0.85, 0.28),
    ]),
    _make('4-4-2', GameFormat.eleven, [
      (Position.gk,  0.50, 0.92),
      (Position.lb,  0.15, 0.75), (Position.cb, 0.38, 0.75), (Position.cb, 0.62, 0.75), (Position.rb, 0.85, 0.75),
      (Position.lmf, 0.15, 0.55), (Position.cmf, 0.38, 0.52), (Position.cmf, 0.62, 0.52), (Position.rmf, 0.85, 0.55),
      (Position.cf,  0.35, 0.22), (Position.cf, 0.65, 0.22),
    ]),
    _make('3-4-2-1', GameFormat.eleven, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.25, 0.75), (Position.cb, 0.50, 0.78), (Position.cb, 0.75, 0.75),
      (Position.lmf, 0.12, 0.57), (Position.cmf, 0.38, 0.54), (Position.cmf, 0.62, 0.54), (Position.rmf, 0.88, 0.57),
      (Position.ss,  0.35, 0.35), (Position.ss, 0.65, 0.35),
      (Position.cf,  0.50, 0.18),
    ]),
    _make('4-2-3-1', GameFormat.eleven, [
      (Position.gk,  0.50, 0.92),
      (Position.lb,  0.15, 0.75), (Position.cb, 0.38, 0.75), (Position.cb, 0.62, 0.75), (Position.rb, 0.85, 0.75),
      (Position.dmf, 0.38, 0.58), (Position.dmf, 0.62, 0.58),
      (Position.lw,  0.15, 0.40), (Position.amf, 0.50, 0.38), (Position.rw, 0.85, 0.40),
      (Position.cf,  0.50, 0.20),
    ]),
    _make('3-5-2', GameFormat.eleven, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.25, 0.75), (Position.cb, 0.50, 0.78), (Position.cb, 0.75, 0.75),
      (Position.lmf, 0.10, 0.52), (Position.cmf, 0.32, 0.54), (Position.cmf, 0.50, 0.50), (Position.cmf, 0.68, 0.54), (Position.rmf, 0.90, 0.52),
      (Position.cf,  0.35, 0.22), (Position.cf, 0.65, 0.22),
    ]),
  ];

  static List<Formation> get _eight => [
    _make('2-3-2', GameFormat.eight, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.30, 0.74), (Position.cb, 0.70, 0.74),
      (Position.lmf, 0.18, 0.52), (Position.cmf, 0.50, 0.48), (Position.rmf, 0.82, 0.52),
      (Position.cf,  0.35, 0.22), (Position.cf, 0.65, 0.22),
    ]),
    _make('3-3-1', GameFormat.eight, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.22, 0.74), (Position.cb, 0.50, 0.77), (Position.cb, 0.78, 0.74),
      (Position.lmf, 0.22, 0.50), (Position.cmf, 0.50, 0.46), (Position.rmf, 0.78, 0.50),
      (Position.cf,  0.50, 0.20),
    ]),
    _make('1-3-2-1', GameFormat.eight, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.50, 0.76),
      (Position.lmf, 0.20, 0.58), (Position.cmf, 0.50, 0.55), (Position.rmf, 0.80, 0.58),
      (Position.ss,  0.35, 0.36), (Position.ss, 0.65, 0.36),
      (Position.cf,  0.50, 0.20),
    ]),
    _make('2-4-1', GameFormat.eight, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.30, 0.75), (Position.cb, 0.70, 0.75),
      (Position.lmf, 0.15, 0.52), (Position.cmf, 0.38, 0.50), (Position.cmf, 0.62, 0.50), (Position.rmf, 0.85, 0.52),
      (Position.cf,  0.50, 0.20),
    ]),
  ];

  static List<Formation> get _seven => [
    _make('2-3-1', GameFormat.seven, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.28, 0.74), (Position.cb, 0.72, 0.74),
      (Position.lmf, 0.18, 0.50), (Position.cmf, 0.50, 0.46), (Position.rmf, 0.82, 0.50),
      (Position.cf,  0.50, 0.20),
    ]),
    _make('3-2-1', GameFormat.seven, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.22, 0.74), (Position.cb, 0.50, 0.77), (Position.cb, 0.78, 0.74),
      (Position.cmf, 0.33, 0.50), (Position.cmf, 0.67, 0.50),
      (Position.cf,  0.50, 0.20),
    ]),
    _make('2-2-2', GameFormat.seven, [
      (Position.gk,  0.50, 0.92),
      (Position.cb,  0.28, 0.74), (Position.cb, 0.72, 0.74),
      (Position.cmf, 0.28, 0.52), (Position.cmf, 0.72, 0.52),
      (Position.cf,  0.33, 0.22), (Position.cf, 0.67, 0.22),
    ]),
  ];

  static List<Formation> get _five => [
    _make('1-2-1', GameFormat.five, [
      (Position.gk,  0.50, 0.90),
      (Position.cb,  0.28, 0.68), (Position.cb, 0.72, 0.68),
      (Position.amf, 0.50, 0.42),
      (Position.cf,  0.50, 0.18),
    ]),
    _make('2-1-1', GameFormat.five, [
      (Position.gk,  0.50, 0.90),
      (Position.cb,  0.28, 0.68), (Position.cb, 0.72, 0.68),
      (Position.cmf, 0.50, 0.46),
      (Position.cf,  0.50, 0.20),
    ]),
    _make('1-1-2', GameFormat.five, [
      (Position.gk,  0.50, 0.90),
      (Position.cb,  0.50, 0.68),
      (Position.cmf, 0.50, 0.46),
      (Position.cf,  0.30, 0.20), (Position.cf, 0.70, 0.20),
    ]),
  ];

  static Formation _make(
    String name,
    GameFormat format,
    List<(Position, double, double)> slots,
  ) {
    return Formation(
      name: name,
      gameFormat: format,
      slots: slots.map((s) => FormationSlot(position: s.$1, xRatio: s.$2, yRatio: s.$3)).toList(),
    );
  }
}
