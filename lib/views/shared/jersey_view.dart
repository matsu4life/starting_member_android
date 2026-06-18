import 'package:flutter/material.dart';
import '../../models/team.dart';

class UniformView extends StatelessWidget {
  final Color primaryColor;
  final Color secondaryColor;
  final JerseyPattern pattern;
  final Color pantsColor;
  final double size;

  const UniformView({
    super.key,
    required this.primaryColor,
    required this.secondaryColor,
    required this.pattern,
    required this.pantsColor,
    this.size = 130,
  });


  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        JerseyShirtView(
          primaryColor: primaryColor,
          secondaryColor: secondaryColor,
          pattern: pattern,
          size: size,
        ),
        SizedBox(height: size * 0.015),
        JerseyShortsView(color: pantsColor, size: size),
      ],
    );
  }
}

class JerseyShirtView extends StatelessWidget {
  final Color primaryColor;
  final Color secondaryColor;
  final JerseyPattern pattern;
  final double size;

  const JerseyShirtView({
    super.key,
    required this.primaryColor,
    required this.secondaryColor,
    required this.pattern,
    this.size = 130,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.92,
      child: CustomPaint(
        painter: _ShirtPainter(
          primary: primaryColor,
          secondary: secondaryColor,
          pattern: pattern,
        ),
      ),
    );
  }
}

class _ShirtPainter extends CustomPainter {
  final Color primary;
  final Color secondary;
  final JerseyPattern pattern;

  _ShirtPainter({required this.primary, required this.secondary, required this.pattern});

  Offset _p(double x, double y, double w, double h) => Offset(x * w, y * h);

  Path _shirtPath(double w, double h) {
    final path = Path();
    path.moveTo(w * 0.37, 0);
    path.quadraticBezierTo(w * 0.15, 0, w * 0.02, h * 0.18);
    path.quadraticBezierTo(w * -0.02, h * 0.34, w * 0.05, h * 0.47);
    path.quadraticBezierTo(w * 0.10, h * 0.48, w * 0.23, h * 0.41);
    path.lineTo(w * 0.20, h);
    path.lineTo(w * 0.80, h);
    path.lineTo(w * 0.77, h * 0.41);
    path.quadraticBezierTo(w * 0.90, h * 0.48, w * 0.95, h * 0.47);
    path.quadraticBezierTo(w * 1.02, h * 0.34, w * 0.98, h * 0.18);
    path.quadraticBezierTo(w * 0.85, 0, w * 0.63, 0);
    path.lineTo(w * 0.57, 0);
    path.lineTo(w * 0.50, h * 0.17);
    path.lineTo(w * 0.43, 0);
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shirt = _shirtPath(w, h);

    // クリップして塗りつぶし
    canvas.save();
    canvas.clipPath(shirt);

    // 背景（プライマリ）
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = primary);

    // パターン
    switch (pattern) {
      case JerseyPattern.stripes:
        final n = 10;
        final sw = w / n;
        final p2 = Paint()..color = secondary;
        for (int i = 1; i < n; i += 2) {
          canvas.drawRect(Rect.fromLTWH(i * sw, 0, sw, h), p2);
        }
      case JerseyPattern.border:
        final n = 8;
        final sh = h / n;
        final p2 = Paint()..color = secondary;
        for (int i = 1; i < n; i += 2) {
          canvas.drawRect(Rect.fromLTWH(0, i * sh, w, sh), p2);
        }
      case JerseyPattern.solid:
        break;
      case JerseyPattern.halves:
        final p2 = Paint()..color = secondary;
        canvas.drawRect(Rect.fromLTWH(w * 0.5, 0, w * 0.5, h), p2);
      case JerseyPattern.quarters:
        final p2 = Paint()..color = secondary;
        canvas.drawRect(Rect.fromLTWH(0, h * 0.5, w * 0.5, h * 0.5), p2);
        canvas.drawRect(Rect.fromLTWH(w * 0.5, 0, w * 0.5, h * 0.5), p2);
      case JerseyPattern.diagonal:
        final p2 = Paint()..color = secondary;
        final dp = Path()
          ..moveTo(w * 0.5, 0)
          ..lineTo(w, 0)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(dp, p2);
    }

    // 袖の陰影
    canvas.drawPath(_leftSleeve(w, h), Paint()..color = Colors.black.withValues(alpha: 0.07));
    canvas.drawPath(_rightSleeve(w, h), Paint()..color = Colors.black.withValues(alpha: 0.04));
    canvas.restore();

    // 衿（白）
    final collar = Path()
      ..moveTo(w * 0.37, 0)
      ..lineTo(w * 0.43, 0)
      ..lineTo(w * 0.50, h * 0.17)
      ..lineTo(w * 0.57, 0)
      ..lineTo(w * 0.63, 0)
      ..lineTo(w * 0.57, 0)
      ..lineTo(w * 0.50, h * 0.17)
      ..lineTo(w * 0.43, 0)
      ..close();
    canvas.drawPath(collar, Paint()..color = Colors.white);

    // Vネックライン
    final vLine = Path()
      ..moveTo(w * 0.43, 0)
      ..lineTo(w * 0.50, h * 0.17)
      ..lineTo(w * 0.57, 0);
    canvas.drawPath(
        vLine,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (w * 0.022).clamp(2, 10));

    // アウトライン
    canvas.drawPath(
        shirt,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
  }

  Path _leftSleeve(double w, double h) {
    return Path()
      ..moveTo(w * 0.37, 0)
      ..quadraticBezierTo(w * 0.15, 0, w * 0.02, h * 0.18)
      ..quadraticBezierTo(w * -0.02, h * 0.34, w * 0.05, h * 0.47)
      ..quadraticBezierTo(w * 0.10, h * 0.48, w * 0.23, h * 0.41)
      ..lineTo(w * 0.23, h * 0.20)
      ..close();
  }

  Path _rightSleeve(double w, double h) {
    return Path()
      ..moveTo(w * 0.63, 0)
      ..quadraticBezierTo(w * 0.85, 0, w * 0.98, h * 0.18)
      ..quadraticBezierTo(w * 1.02, h * 0.34, w * 0.95, h * 0.47)
      ..quadraticBezierTo(w * 0.90, h * 0.48, w * 0.77, h * 0.41)
      ..lineTo(w * 0.77, h * 0.20)
      ..close();
  }

  @override
  bool shouldRepaint(_ShirtPainter old) =>
      old.primary != primary || old.secondary != secondary || old.pattern != pattern;
}

class JerseyShortsView extends StatelessWidget {
  final Color color;
  final double size;

  const JerseyShortsView({super.key, required this.color, this.size = 130});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 0.84,
      height: size * 0.55,
      child: CustomPaint(painter: _ShortsPainter(color: color)),
    );
  }
}

class _ShortsPainter extends CustomPainter {
  final Color color;
  _ShortsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final full = Path()
      ..moveTo(w * 0.18, 0)
      ..lineTo(w * 0.82, 0)
      ..lineTo(w * 0.88, h)
      ..lineTo(w * 0.54, h)
      ..quadraticBezierTo(w * 0.50, h * 0.52, w * 0.46, h)
      ..lineTo(w * 0.12, h)
      ..close();

    canvas.drawPath(full, Paint()..color = color);

    // ウエストバンド
    canvas.drawRect(
      Rect.fromLTWH(w * 0.18, 0, w * 0.64, h * 0.18),
      Paint()..color = color.withValues(alpha: 0.75),
    );

    // 股下の影
    final crotch = Path()
      ..moveTo(w * 0.50, h * 0.55)
      ..lineTo(w * 0.46, h)
      ..lineTo(w * 0.54, h)
      ..close();
    canvas.drawPath(crotch, Paint()..color = Colors.black.withValues(alpha: 0.08));

    // アウトライン
    canvas.drawPath(
        full,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_ShortsPainter old) => old.color != color;
}

// カラープリセット（iOSと同一）
const jerseyColorPresets = [
  ('FFFFFF', '白'), ('F0F0F0', 'オフホワイト'), ('000000', '黒'), ('374151', 'チャコール'),
  ('CC0000', '赤'), ('FF4444', '明るい赤'), ('FF8C00', 'オレンジ'), ('FACC15', '黄'),
  ('16A34A', '緑'), ('15803D', '深緑'), ('2563EB', '青'), ('1D4ED8', 'ダーク青'),
  ('0E7490', 'シアン'), ('7C3AED', '紫'), ('DB2777', 'ピンク'), ('BE185D', '深ピンク'),
  ('92400E', '茶'), ('78350F', 'こげ茶'), ('6B7280', 'グレー'), ('9CA3AF', 'シルバー'),
  ('B91C1C', 'バーガンディ'), ('1E40AF', 'ネイビー'), ('065F46', 'モスグリーン'), ('4C1D95', 'インディゴ'),
];

Color hexToColor(String hex) {
  try {
    return Color(int.parse('FF$hex', radix: 16));
  } catch (_) {
    return const Color(0xFF2563EB);
  }
}
