import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AppBrand extends StatelessWidget {
  const AppBrand({this.inverted = false, super.key});

  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: inverted ? AppColors.lime : AppColors.primaryDark,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.layers_outlined,
            size: 24,
            color: inverted ? AppColors.primaryDark : AppColors.lime,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'Agile Knowledge',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'DM Sans',
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: inverted ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class Landscape extends StatelessWidget {
  const Landscape({super.key});

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: CustomPaint(painter: _LandscapePainter(), child: SizedBox.expand()),
    );
  }
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = const Color(0xFFFF985F);
    final radius = math.min(w * .1225, h * .24);
    canvas.drawCircle(Offset(w * .66, radius + h * .06), radius, paint);
    paint.color = const Color(0xFF78ACA0);
    for (var i = 0; i < 6; i++) {
      final start = Offset(w * (.12 + .031 * i), h * (.16 + .031 * i));
      canvas.drawLine(start, start + Offset(w * .13, 0), paint..strokeWidth = 1);
    }

    const hills = [
      (Color(0xFF318F76), Color(0xFF56AE8D)),
      (Color(0xFF87CCA0), Color(0xFFAAE1B4)),
      (AppColors.lime, Color(0xFFB4DB58)),
    ];
    for (var layer = 0; layer < hills.length; layer++) {
      final ridge = Path()..moveTo(0, h);
      for (var i = 1; i <= 100; i++) {
        final x = i / 100;
        final y = switch (layer) {
          0 => .54 + .14 * math.cos(8 * x - .8) + .08 * math.sin(5 * x),
          1 => .59 + .18 * math.cos(6 * x + 2.6) + .034 * math.sin(10 * x),
          _ => .74 + .22 * math.sin(4.7 * x - .58),
        };
        ridge.lineTo(w * x, h * (1 - (1 - y) * (1 - math.exp(-13 * x))));
      }
      final hill = Path.from(ridge)
        ..lineTo(w, h)
        ..close();
      paint
        ..style = PaintingStyle.fill
        ..color = hills[layer].$1;
      canvas.drawPath(hill, paint);
      paint
        ..style = PaintingStyle.stroke
        ..color = hills[layer].$2;
      for (var line = 1; line < 12; line++) {
        canvas.save();
        canvas.translate(0, h * line / 12);
        canvas.scale(1, 1 - line / 12);
        canvas.drawPath(ridge, paint);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_LandscapePainter oldDelegate) => false;
}
