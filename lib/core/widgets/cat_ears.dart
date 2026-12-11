import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 猫耳つきのアイコンで、箱に対するアイコンの直径の比。
///
/// 耳を箱の中に収めるぶん、アイコンを小さくして箱の下に寄せる。
const catAvatarRatio = 0.78;

/// isCat のユーザーのアイコンの後ろに描く猫耳。
///
/// [width] 四方の箱に、直径 `width * catAvatarRatio` のアイコンが下寄せで
/// 載る前提で描く。耳の根元はアイコンの円の内側から生やし、手前のアイコンで
/// 隠れるようにして、頭から生えて見えるようにする。
class CatEars extends StatelessWidget {
  const CatEars({
    super.key,
    required this.width,
    required this.color,
    this.outlineColor,
    this.outlineWidth = 0,
  });

  /// アイコンの箱の幅。
  final double width;

  /// 耳の色。アイコンの平均色（無ければ下地の色）を渡す。不透明であること。
  final Color color;

  /// アイコンの縁取りと同じ色・太さで耳も縁取る。
  final Color? outlineColor;
  final double outlineWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(width),
      painter: CatEarsPainter(
        color: color,
        innerColor: innerEarColor(color),
        outlineColor: outlineColor,
        outlineWidth: outlineWidth,
      ),
    );
  }

  /// 耳の内側。明るい色はやや暗く、暗い色はやや明るくして、どちらでも見分けられるようにする。
  static Color innerEarColor(Color color) {
    final isLight = color.computeLuminance() > 0.4;
    return Color.lerp(
      color,
      isLight ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
      0.18,
    )!;
  }
}

class CatEarsPainter extends CustomPainter {
  const CatEarsPainter({
    required this.color,
    required this.innerColor,
    this.outlineColor,
    this.outlineWidth = 0,
  });

  final Color color;
  final Color innerColor;
  final Color? outlineColor;
  final double outlineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = s * catAvatarRatio / 2;
    final center = Offset(s / 2, s - r);

    final outer = Paint()
      ..color = color
      ..isAntiAlias = true;
    final inner = Paint()
      ..color = innerColor
      ..isAntiAlias = true;

    /// 真上から [side] の向きへ [deg] 度、中心から [dist] (半径比) の点。
    Offset at(double side, double deg, double dist) {
      final a = deg * math.pi / 180;
      return center + Offset(side * math.sin(a), -math.cos(a)) * (r * dist);
    }

    /// [side] が -1 なら左耳、1 なら右耳。
    void ear(double side) {
      // 根元は円の内側に置き、アイコンで隠れるようにする。
      final b1 = at(side, 6, 0.75);
      final b2 = at(side, 70, 0.75);
      // 先は外へ倒し、根元を広く取る。細長いと狐になる。
      final tip = at(side, 36, 1.58);
      // 辺を少し外へ膨らませる。
      final c1 = at(side, 18, 1.25);
      final c2 = at(side, 58, 1.25);

      final earPath = Path()
        ..moveTo(b1.dx, b1.dy)
        ..quadraticBezierTo(c1.dx, c1.dy, tip.dx, tip.dy)
        ..quadraticBezierTo(c2.dx, c2.dy, b2.dx, b2.dy)
        ..close();
      if (outlineColor case final outline? when outlineWidth > 0) {
        // 線の外側半分だけが見えるよう、太さを倍にして塗りの下に描く。
        canvas.drawPath(
          earPath,
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = outlineWidth * 2
            ..strokeJoin = StrokeJoin.round
            ..isAntiAlias = true,
        );
      }
      canvas.drawPath(earPath, outer);

      // 内側は同じ形を根元寄りに縮めて描き、輪郭を残す。
      final focus = at(side, 38, 0.85);
      Offset shrink(Offset p) => focus + (p - focus) * 0.55;
      final ib1 = shrink(b1);
      final ib2 = shrink(b2);
      final itip = shrink(tip);
      final ic1 = shrink(c1);
      final ic2 = shrink(c2);
      canvas.drawPath(
        Path()
          ..moveTo(ib1.dx, ib1.dy)
          ..quadraticBezierTo(ic1.dx, ic1.dy, itip.dx, itip.dy)
          ..quadraticBezierTo(ic2.dx, ic2.dy, ib2.dx, ib2.dy)
          ..close(),
        inner,
      );
    }

    ear(-1);
    ear(1);
  }

  @override
  bool shouldRepaint(CatEarsPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.innerColor != innerColor ||
      oldDelegate.outlineColor != outlineColor ||
      oldDelegate.outlineWidth != outlineWidth;
}
