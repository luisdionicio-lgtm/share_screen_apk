import 'package:flutter/material.dart';

import '../theme/screenlink_theme.dart';

class NeonBackground extends StatelessWidget {
  const NeonBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF020819), LinkColors.background, Color(0xFF0B0530)],
      ),
    ),
    child: CustomPaint(painter: _NeonPainter(), child: child),
  );
}

class _NeonPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (final bottom in [false, true]) {
      final path = Path();
      final y = bottom ? size.height * .9 : size.height * .22;
      path.moveTo(-40, y - 90);
      path.cubicTo(
        size.width * .3,
        y + 120,
        size.width * .6,
        y - 160,
        size.width + 40,
        y - 40,
      );
      final rect = Offset.zero & size;
      for (final width in [22.0, 5.0, 1.1]) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..shader = const LinearGradient(
              colors: [Colors.cyanAccent, LinkColors.blue, LinkColors.purple],
            ).createShader(rect)
            ..color = Colors.white.withValues(alpha: width > 5 ? .05 : .18)
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              width > 5 ? 22 : 2,
            ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
