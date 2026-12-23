import 'package:flutter/material.dart';

class SanctuaryBackground extends StatelessWidget {
  final Widget child;

  const SanctuaryBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        // Base Canvas & Scenic Painter
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _SanctuaryScenicPainter(isDark: isDark),
            ),
          ),
        ),
        // Content Foreground
        child,
      ],
    );
  }
}

class _SanctuaryScenicPainter extends CustomPainter {
  final bool isDark;
  const _SanctuaryScenicPainter({this.isDark = false});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Sky Gradient (Day: Cream/Tan; Night: Deep Charcoal/Indigo/Earthy Slate)
    final skyColors = isDark
        ? const [
            Color(0xFF0F110E),
            Color(0xFF161914),
            Color(0xFF1D221B),
          ]
        : const [
            Color(0xFFFDF6E3),
            Color(0xFFFBFBE2),
            Color(0xFFEFEFD7),
          ];

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: skyColors,
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // 2. Celestial Orb (Day: Terracotta glowing sun; Night: Ethereal silver moon & amber corona)
    final sunCenter = Offset(w * 0.78, h * 0.12);
    final sunRadius = (w * 0.22).clamp(65.0, 140.0);

    final glowColors = isDark
        ? [
            const Color(0xFFE2E8F0).withValues(alpha: 0.35),
            const Color(0xFF64748B).withValues(alpha: 0.15),
            Colors.transparent,
          ]
        : [
            const Color(0xFFFFDAD5).withValues(alpha: 0.85),
            const Color(0xFFF4C2BA).withValues(alpha: 0.4),
            const Color(0xFFFBFBE2).withValues(alpha: 0.0),
          ];

    final sunGlowPaint = Paint()
      ..shader = RadialGradient(
        colors: glowColors,
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius * 1.5));
    canvas.drawCircle(sunCenter, sunRadius * 1.5, sunGlowPaint);

    final coreColor = isDark
        ? const Color(0xFFE2E8F0).withValues(alpha: 0.6)
        : const Color(0xFFFFDAD5).withValues(alpha: 0.75);

    final sunCorePaint = Paint()..color = coreColor;
    canvas.drawCircle(sunCenter, sunRadius * 0.75, sunCorePaint);

    // 3. Layer 1: Distant Peaks
    final pathFar = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.65)
      ..cubicTo(w * 0.15, h * 0.58, w * 0.25, h * 0.68, w * 0.42, h * 0.56)
      ..cubicTo(w * 0.60, h * 0.48, w * 0.75, h * 0.62, w * 0.88, h * 0.52)
      ..cubicTo(w * 0.94, h * 0.48, w * 0.98, h * 0.54, w, h * 0.52)
      ..lineTo(w, h)
      ..close();

    final paintFar = Paint()
      ..color = isDark
          ? const Color(0xFF262C24).withValues(alpha: 0.5)
          : const Color(0xFFE4E4CC).withValues(alpha: 0.45)
      ..isAntiAlias = true;
    canvas.drawPath(pathFar, paintFar);

    // 4. Layer 2: Mid-range Range
    final pathMid = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.74)
      ..cubicTo(w * 0.18, h * 0.64, w * 0.32, h * 0.78, w * 0.50, h * 0.68)
      ..cubicTo(w * 0.65, h * 0.59, w * 0.80, h * 0.76, w, h * 0.66)
      ..lineTo(w, h)
      ..close();

    final paintMid = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                const Color(0xFF333B2F).withValues(alpha: 0.55),
                const Color(0xFF232820).withValues(alpha: 0.75),
              ]
            : [
                const Color(0xFFD48C70).withValues(alpha: 0.38),
                const Color(0xFFBD7B60).withValues(alpha: 0.55),
              ],
      ).createShader(Rect.fromLTWH(0, h * 0.60, w, h * 0.40))
      ..isAntiAlias = true;
    canvas.drawPath(pathMid, paintMid);

    // 5. Layer 3: Atmospheric Teal Forest Ridge
    final pathTeal = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.84)
      ..cubicTo(w * 0.12, h * 0.78, w * 0.28, h * 0.86, w * 0.46, h * 0.80)
      ..cubicTo(w * 0.68, h * 0.74, w * 0.85, h * 0.88, w, h * 0.81)
      ..lineTo(w, h)
      ..close();

    final paintTeal = Paint()
      ..color = isDark
          ? const Color(0xFF0D373B).withValues(alpha: 0.45)
          : const Color(0xFF005860).withValues(alpha: 0.14)
      ..isAntiAlias = true;
    canvas.drawPath(pathTeal, paintTeal);

    // 6. Layer 4: Foreground Bold Base
    final pathFront = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.90)
      ..cubicTo(w * 0.22, h * 0.84, w * 0.45, h * 0.93, w * 0.70, h * 0.87)
      ..cubicTo(w * 0.88, h * 0.83, w * 0.95, h * 0.89, w, h * 0.88)
      ..lineTo(w, h)
      ..close();

    final paintFront = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? [
                const Color(0xFF141712).withValues(alpha: 0.65),
                const Color(0xFF0B0D0A).withValues(alpha: 0.90),
              ]
            : [
                const Color(0xFF922B20).withValues(alpha: 0.12),
                const Color(0xFF54433C).withValues(alpha: 0.20),
              ],
      ).createShader(Rect.fromLTWH(0, h * 0.80, w, h * 0.20))
      ..isAntiAlias = true;
    canvas.drawPath(pathFront, paintFront);
  }

  @override
  bool shouldRepaint(covariant _SanctuaryScenicPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
