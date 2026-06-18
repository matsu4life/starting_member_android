import 'lineup.dart';
import 'player.dart';

class FormationPresets {
  static List<Formation> forFormat(GameFormat format) {
    switch (format) {
      case GameFormat.eleven:
        return _eleven;
      case GameFormat.eight:
        return _eight;
      case GameFormat.seven:
        return _seven;
      case GameFormat.five:
        return _five;
      case GameFormat.custom:
        return [];
    }
  }

  static List<Formation> get _eleven => [
        _make('4-3-3', GameFormat.eleven, [
          (Position.gk,  0.50, 0.90),
          (Position.rb,  0.15, 0.72), (Position.cb, 0.38, 0.72),
          (Position.cb,  0.62, 0.72), (Position.lb, 0.85, 0.72),
          (Position.cmf, 0.25, 0.52), (Position.cmf, 0.50, 0.52), (Position.cmf, 0.75, 0.52),
          (Position.rw,  0.15, 0.28), (Position.cf, 0.50, 0.22), (Position.lw, 0.85, 0.28),
        ]),
        _make('4-4-2', GameFormat.eleven, [
          (Position.gk,  0.50, 0.90),
          (Position.rb,  0.15, 0.72), (Position.cb, 0.38, 0.72),
          (Position.cb,  0.62, 0.72), (Position.lb, 0.85, 0.72),
          (Position.rmf, 0.15, 0.52), (Position.cmf, 0.38, 0.52),
          (Position.cmf, 0.62, 0.52), (Position.lmf, 0.85, 0.52),
          (Position.cf,  0.35, 0.25), (Position.cf, 0.65, 0.25),
        ]),
        _make('4-2-3-1', GameFormat.eleven, [
          (Position.gk,  0.50, 0.90),
          (Position.rb,  0.15, 0.75), (Position.cb, 0.38, 0.75),
          (Position.cb,  0.62, 0.75), (Position.lb, 0.85, 0.75),
          (Position.dmf, 0.38, 0.58), (Position.dmf, 0.62, 0.58),
          (Position.rmf, 0.15, 0.40), (Position.amf, 0.50, 0.38), (Position.lmf, 0.85, 0.40),
          (Position.cf,  0.50, 0.20),
        ]),
        _make('3-5-2', GameFormat.eleven, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.25, 0.73), (Position.cb, 0.50, 0.73), (Position.cb, 0.75, 0.73),
          (Position.rmf, 0.10, 0.52), (Position.cmf, 0.30, 0.50),
          (Position.cmf, 0.50, 0.50), (Position.cmf, 0.70, 0.50), (Position.lmf, 0.90, 0.52),
          (Position.cf,  0.35, 0.25), (Position.cf, 0.65, 0.25),
        ]),
      ];

  static List<Formation> get _eight => [
        _make('3-3-1', GameFormat.eight, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.20, 0.70), (Position.cb, 0.50, 0.70), (Position.cb, 0.80, 0.70),
          (Position.rmf, 0.20, 0.48), (Position.cmf, 0.50, 0.48), (Position.lmf, 0.80, 0.48),
          (Position.cf,  0.50, 0.22),
        ]),
        _make('2-4-1', GameFormat.eight, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.30, 0.72), (Position.cb, 0.70, 0.72),
          (Position.rmf, 0.15, 0.50), (Position.cmf, 0.38, 0.50),
          (Position.cmf, 0.62, 0.50), (Position.lmf, 0.85, 0.50),
          (Position.cf,  0.50, 0.22),
        ]),
      ];

  static List<Formation> get _seven => [
        _make('3-2-1', GameFormat.seven, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.20, 0.70), (Position.cb, 0.50, 0.70), (Position.cb, 0.80, 0.70),
          (Position.cmf, 0.30, 0.48), (Position.cmf, 0.70, 0.48),
          (Position.cf,  0.50, 0.22),
        ]),
        _make('2-3-1', GameFormat.seven, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.30, 0.72), (Position.cb, 0.70, 0.72),
          (Position.rmf, 0.15, 0.50), (Position.cmf, 0.50, 0.50), (Position.lmf, 0.85, 0.50),
          (Position.cf,  0.50, 0.22),
        ]),
      ];

  static List<Formation> get _five => [
        _make('2-1-1', GameFormat.five, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.30, 0.67), (Position.cb, 0.70, 0.67),
          (Position.cmf, 0.50, 0.45),
          (Position.cf,  0.50, 0.22),
        ]),
        _make('1-2-1', GameFormat.five, [
          (Position.gk,  0.50, 0.90),
          (Position.cb,  0.50, 0.68),
          (Position.cmf, 0.30, 0.47), (Position.cmf, 0.70, 0.47),
          (Position.cf,  0.50, 0.22),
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
      slots: slots
          .map((s) => FormationSlot(position: s.$1, xRatio: s.$2, yRatio: s.$3))
          .toList(),
    );
  }
}
