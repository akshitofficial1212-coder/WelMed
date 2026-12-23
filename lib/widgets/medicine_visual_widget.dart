import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';

class MedicineVisualWidget extends StatelessWidget {
  final FormFactorType type;
  final double size;

  const MedicineVisualWidget({
    super.key,
    required this.type,
    this.size = 64.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(size, size),
          painter: _MedicinePainter(type),
        ),
      ),
    );
  }
}

class _MedicinePainter extends CustomPainter {
  final FormFactorType type;

  // Refined slate outline color
  static const Color outlineColor = Color(0xFF263238);

  _MedicinePainter(this.type);

  Paint _stroke(double width) => Paint()
    ..color = outlineColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill(Color color) => Paint()
    ..color = color
    ..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final sw = (size.width * 0.045).clamp(1.5, 2.4);

    switch (type) {
      case FormFactorType.tabletRegular:
        _drawTabletCircular(canvas, size, sw);
        break;
      case FormFactorType.tabletOval:
        _drawTabletOval(canvas, size, sw);
        break;
      case FormFactorType.capsule:
        _drawCapsule(canvas, size, sw);
        break;
      case FormFactorType.cream:
        _drawTube(canvas, size, sw,
            isVertical: true,
            bodyColors: const [Color(0xFFA7F3D0), Color(0xFF34D399), Color(0xFF059669)]);
        break;
      case FormFactorType.ointmentGel:
        _drawTube(canvas, size, sw,
            isVertical: false,
            angle: -0.42,
            bodyColors: const [Color(0xFFFED7AA), Color(0xFFFB923C), Color(0xFFEA580C)]);
        break;
      case FormFactorType.paste:
        _drawTube(canvas, size, sw,
            isVertical: false,
            angle: 1.45,
            bodyColors: const [Color(0xFFA7F3D0), Color(0xFF10B981)],
            dollopColor: const Color(0xFFF97316));
        break;
      case FormFactorType.syrupSuspension:
        _drawBottle(canvas, size, sw,
            bodyColors: const [Color(0xFFFDE68A), Color(0xFFF59E0B), Color(0xFFB45309)]);
        break;
      case FormFactorType.elixir:
        _drawBottle(canvas, size, sw,
            bodyColors: const [Color(0xFFE9D5FF), Color(0xFFA855F7), Color(0xFF7E22CE)]);
        break;
      case FormFactorType.drops:
        _drawDrop(canvas, size, sw);
        break;
      case FormFactorType.lozenge:
        _drawLozenge(canvas, size, sw);
        break;
      case FormFactorType.inhalerAerosol:
        _drawInhaler(canvas, size, sw);
        break;
      case FormFactorType.injectionInfusion:
        _drawSyringe(canvas, size, sw);
        break;
      case FormFactorType.suppositoryPessary:
        _drawSuppository(canvas, size, sw);
        break;
      case FormFactorType.patchImplant:
        _drawPatch(canvas, size, sw);
        break;
      case FormFactorType.powder:
        _drawPowder(canvas, size, sw);
        break;
    }
  }

  // 1. Tablet (Circular) - Pressed bevel with debossed groove
  void _drawTabletCircular(Canvas canvas, Size size, double sw) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = size.width * 0.38;

    // Contact shadow
    final shadowRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy + radius * 0.95),
      width: radius * 1.8,
      height: radius * 0.32,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final pillRect = Rect.fromCircle(center: center, radius: radius);

    // Subtle 3D gradient fill (Pure white to soft light slate)
    final gradient = const RadialGradient(
      center: Alignment(-0.35, -0.35),
      radius: 0.85,
      colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
      stops: [0.0, 0.65, 1.0],
    ).createShader(pillRect);

    canvas.drawCircle(center, radius, Paint()..shader = gradient);
    canvas.drawCircle(center, radius, _stroke(sw));

    // Inner rim bevel highlight (top-left arc)
    final bevelPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw * 0.75
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - sw * 0.8),
      math.pi * 0.8,
      math.pi * 0.9,
      false,
      bevelPaint,
    );

    // Debossed scored split line with highlight
    final topPoint = Offset(center.dx, center.dy - radius + sw + 1);
    final bottomPoint = Offset(center.dx, center.dy + radius - sw - 1);

    // Deboss shadow line
    canvas.drawLine(
      topPoint,
      bottomPoint,
      Paint()
        ..color = outlineColor.withValues(alpha: 0.85)
        ..strokeWidth = sw * 0.9
        ..strokeCap = StrokeCap.round,
    );
    // Deboss light glint line right next to it
    canvas.drawLine(
      Offset(topPoint.dx + sw * 0.65, topPoint.dy + 1),
      Offset(bottomPoint.dx + sw * 0.65, bottomPoint.dy - 1),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = sw * 0.6
        ..strokeCap = StrokeCap.round,
    );
  }

  // 2. Tablet (Oval / Caplet) - Smooth warm gold caplet with soft sheen
  void _drawTabletOval(Canvas canvas, Size size, double sw) {
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(-0.45);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    final rect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.5),
      width: size.width * 0.74,
      height: size.height * 0.44,
    );
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(rect.height * 0.5));

    // Contact shadow
    canvas.drawRRect(
      rrect.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Warm golden gradient
    final gradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFEF08A), Color(0xFFFACC15), Color(0xFFEAB308)],
    ).createShader(rect);

    canvas.drawRRect(rrect, Paint()..shader = gradient);
    canvas.drawRRect(rrect, _stroke(sw));

    // Specular gloss streak on upper edge
    final sheenPath = Path()
      ..moveTo(rect.left + rect.height * 0.4, rect.top + rect.height * 0.22)
      ..lineTo(rect.right - rect.height * 0.4, rect.top + rect.height * 0.22);
    canvas.drawPath(
      sheenPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.85
        ..strokeCap = StrokeCap.round,
    );

    // Center break line
    canvas.drawLine(
      Offset(rect.center.dx, rect.top + 2),
      Offset(rect.center.dx, rect.bottom - 2),
      Paint()
        ..color = const Color(0xFFCA8A04)
        ..strokeWidth = sw * 0.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(rect.center.dx + sw * 0.6, rect.top + 3),
      Offset(rect.center.dx + sw * 0.6, rect.bottom - 3),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..strokeWidth = sw * 0.5
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  // 3. Capsule - Glossy gelatin two-tone with light reflection
  void _drawCapsule(Canvas canvas, Size size, double sw) {
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(-0.55);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    final w = size.width * 0.76;
    final h = size.height * 0.40;
    final x = (size.width - w) * 0.5;
    final y = (size.height - h) * 0.5;
    final radius = Radius.circular(h * 0.5);

    final fullRect = Rect.fromLTWH(x, y, w, h);
    final fullRRect = RRect.fromRectAndRadius(fullRect, radius);

    // Contact shadow
    canvas.drawRRect(
      fullRRect.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Left half (Vibrant medical ruby red gradient)
    final leftRect = Rect.fromLTWH(x, y, w * 0.5, h);
    final leftRRect = RRect.fromRectAndCorners(leftRect, topLeft: radius, bottomLeft: radius);
    final redGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFF87171), Color(0xFFEF4444), Color(0xFFB91C1C)],
    ).createShader(leftRect);
    canvas.drawRRect(leftRRect, Paint()..shader = redGradient);

    // Right half (Clean ivory pearl gradient)
    final rightRect = Rect.fromLTWH(x + w * 0.5, y, w * 0.5, h);
    final rightRRect = RRect.fromRectAndCorners(rightRect, topRight: radius, bottomRight: radius);
    final whiteGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
    ).createShader(rightRect);
    canvas.drawRRect(rightRRect, Paint()..shader = whiteGradient);

    // Clean outline
    canvas.drawRRect(fullRRect, _stroke(sw));

    // Realistic seam collar in the middle
    final seamX = x + w * 0.5;
    canvas.drawLine(
      Offset(seamX, y),
      Offset(seamX, y + h),
      Paint()
        ..color = outlineColor
        ..strokeWidth = sw * 0.9,
    );

    // Continuous gloss reflection streak across the top length of the capsule
    final glossPath = Path()
      ..moveTo(x + h * 0.35, y + h * 0.22)
      ..lineTo(x + w - h * 0.35, y + h * 0.22);
    canvas.drawPath(
      glossPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.8
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  // 4. Cream / Ointment / Paste Tube - Cylindrical gradient with crimped tail & ribbed cap
  void _drawTube(Canvas canvas, Size size, double sw, {
    required bool isVertical,
    double angle = 0,
    required List<Color> bodyColors,
    Color? dollopColor,
  }) {
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    if (!isVertical) {
      canvas.rotate(angle);
    }
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    final w = size.width;
    final h = size.height;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.88), width: w * 0.5, height: h * 0.12),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Main Tube Body (tapered cylinder)
    final bodyPath = Path()
      ..moveTo(w * 0.36, h * 0.28)
      ..lineTo(w * 0.64, h * 0.28)
      ..lineTo(w * 0.58, h * 0.78)
      ..lineTo(w * 0.42, h * 0.78)
      ..close();

    final bodyRect = Rect.fromLTWH(w * 0.36, h * 0.28, w * 0.28, h * 0.5);
    final bodyGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: bodyColors,
    ).createShader(bodyRect);

    canvas.drawPath(bodyPath, Paint()..shader = bodyGradient);
    canvas.drawPath(bodyPath, _stroke(sw));

    // Specular body shine
    canvas.drawLine(
      Offset(w * 0.44, h * 0.32),
      Offset(w * 0.46, h * 0.74),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = sw * 0.75
        ..strokeCap = StrokeCap.round,
    );

    // Ribbed Crimped Bottom End
    final crimpRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.81),
      width: w * 0.22,
      height: h * 0.06,
    );
    final crimpRRect = RRect.fromRectAndRadius(crimpRect, const Radius.circular(2));
    canvas.drawRRect(crimpRRect, _fill(bodyColors.first));
    canvas.drawRRect(crimpRRect, _stroke(sw));
    // Crimp lines
    canvas.drawLine(Offset(w * 0.46, h * 0.79), Offset(w * 0.46, h * 0.83), _stroke(sw * 0.6));
    canvas.drawLine(Offset(w * 0.50, h * 0.79), Offset(w * 0.50, h * 0.83), _stroke(sw * 0.6));
    canvas.drawLine(Offset(w * 0.54, h * 0.79), Offset(w * 0.54, h * 0.83), _stroke(sw * 0.6));

    // Tube Cap
    final capRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.19),
      width: w * 0.22,
      height: h * 0.16,
    );
    final capRRect = RRect.fromRectAndRadius(capRect, const Radius.circular(3));
    canvas.drawRRect(
      capRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9), Color(0xFFCBD5E1)],
        ).createShader(capRect),
    );
    canvas.drawRRect(capRRect, _stroke(sw));

    // Optional extruded dollop / swirl
    if (dollopColor != null) {
      final dollopPath = Path()
        ..moveTo(w * 0.5, h * 0.10)
        ..cubicTo(w * 0.6, h * 0.08, w * 0.65, h * 0.15, w * 0.5, h * 0.15)
        ..cubicTo(w * 0.4, h * 0.15, w * 0.42, h * 0.09, w * 0.5, h * 0.10);
      canvas.drawPath(dollopPath, _fill(dollopColor));
      canvas.drawPath(dollopPath, _stroke(sw * 0.8));
    }

    canvas.restore();
  }

  // 5. Bottle (Syrup / Elixir) - Apothecary glass bottle with liquid volume, label & cap
  void _drawBottle(Canvas canvas, Size size, double sw, {required List<Color> bodyColors}) {
    final w = size.width;
    final h = size.height;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.90), width: w * 0.54, height: h * 0.12),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Glass bottle body
    final bodyRect = Rect.fromLTWH(w * 0.28, h * 0.38, w * 0.44, h * 0.50);
    final bodyRRect = RRect.fromRectAndRadius(bodyRect, const Radius.circular(8));

    final glassGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: bodyColors,
    ).createShader(bodyRect);

    canvas.drawRRect(bodyRRect, Paint()..shader = glassGradient);
    canvas.drawRRect(bodyRRect, _stroke(sw));

    // Neck
    final neckRect = Rect.fromLTWH(w * 0.40, h * 0.24, w * 0.20, h * 0.14);
    canvas.drawRect(neckRect, Paint()..shader = glassGradient);
    canvas.drawRect(neckRect, _stroke(sw));

    // Liquid surface meniscus curve
    final meniscusPath = Path()
      ..moveTo(bodyRect.left + 2, bodyRect.top + bodyRect.height * 0.25)
      ..quadraticBezierTo(
          bodyRect.center.dx,
          bodyRect.top + bodyRect.height * 0.28,
          bodyRect.right - 2,
          bodyRect.top + bodyRect.height * 0.25);
    canvas.drawPath(
      meniscusPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.75,
    );

    // Rx Label
    final labelRect = Rect.fromCenter(
      center: Offset(w * 0.5, bodyRect.center.dy + 4),
      width: bodyRect.width * 0.72,
      height: bodyRect.height * 0.48,
    );
    final labelRRect = RRect.fromRectAndRadius(labelRect, const Radius.circular(4));
    canvas.drawRRect(labelRRect, _fill(Colors.white));
    canvas.drawRRect(labelRRect, _stroke(sw * 0.75));

    // Micro prescription indicator lines on label
    final linePaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = sw * 0.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(labelRect.left + 5, labelRect.top + labelRect.height * 0.35),
      Offset(labelRect.right - 5, labelRect.top + labelRect.height * 0.35),
      linePaint,
    );
    canvas.drawLine(
      Offset(labelRect.left + 5, labelRect.top + labelRect.height * 0.65),
      Offset(labelRect.left + labelRect.width * 0.55, labelRect.top + labelRect.height * 0.65),
      linePaint,
    );

    // Cap with safety ridges
    final capRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.18),
      width: w * 0.28,
      height: h * 0.12,
    );
    final capRRect = RRect.fromRectAndRadius(capRect, const Radius.circular(3));
    canvas.drawRRect(
      capRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9), Color(0xFFCBD5E1)],
        ).createShader(capRect),
    );
    canvas.drawRRect(capRRect, _stroke(sw));
  }

  // 6. Drops - Translucent fluid droplet with curved specular crescent
  void _drawDrop(Canvas canvas, Size size, double sw) {
    final w = size.width;
    final h = size.height;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.90), width: w * 0.44, height: h * 0.12),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final path = Path();
    path.moveTo(w * 0.5, h * 0.14);
    path.cubicTo(w * 0.82, h * 0.46, w * 0.86, h * 0.74, w * 0.5, h * 0.88);
    path.cubicTo(w * 0.14, h * 0.74, w * 0.18, h * 0.46, w * 0.5, h * 0.14);
    path.close();

    final dropGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF60A5FA), Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(path, Paint()..shader = dropGradient);
    canvas.drawPath(path, _stroke(sw));

    // Specular highlight crescent along the top-left shoulder
    final hlPath = Path()
      ..moveTo(w * 0.45, h * 0.32)
      ..quadraticBezierTo(w * 0.28, h * 0.56, w * 0.40, h * 0.74);
    canvas.drawPath(
      hlPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.9
        ..strokeCap = StrokeCap.round,
    );

    // Glowing base reflection
    canvas.drawCircle(
      Offset(w * 0.58, h * 0.74),
      w * 0.05,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  // 7. Lozenge - Translucent berry lozenge with embossed core
  void _drawLozenge(Canvas canvas, Size size, double sw) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final radius = size.width * 0.36;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(center.dx, center.dy + radius * 0.95), width: radius * 1.8, height: radius * 0.3),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = const RadialGradient(
      center: Alignment(-0.3, -0.3),
      radius: 0.85,
      colors: [Color(0xFFFB7185), Color(0xFFF43F5E), Color(0xFFBE123C)],
    ).createShader(rect);

    canvas.drawCircle(center, radius, Paint()..shader = gradient);
    canvas.drawCircle(center, radius, _stroke(sw));

    // Inner beveled rim
    canvas.drawCircle(
      center,
      radius * 0.65,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.8,
    );

    // Subtle center diamond/cross
    final d = radius * 0.25;
    final diamond = Path()
      ..moveTo(center.dx, center.dy - d)
      ..lineTo(center.dx + d, center.dy)
      ..lineTo(center.dx, center.dy + d)
      ..lineTo(center.dx - d, center.dy)
      ..close();
    canvas.drawPath(diamond, _fill(Colors.white.withValues(alpha: 0.75)));
  }

  // 8. Inhaler / Aerosol - Ergonomic actuator body in sky blue with metallic canister
  void _drawInhaler(Canvas canvas, Size size, double sw) {
    final w = size.width;
    final h = size.height;

    // Main L-shaped body
    final path = Path()
      ..moveTo(w * 0.36, h * 0.22)
      ..lineTo(w * 0.62, h * 0.22)
      ..lineTo(w * 0.62, h * 0.50)
      ..lineTo(w * 0.82, h * 0.54)
      ..lineTo(w * 0.82, h * 0.78)
      ..lineTo(w * 0.36, h * 0.78)
      ..close();

    final inhalerGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFBAE6FD), Color(0xFF38BDF8), Color(0xFF0284C7)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(path, Paint()..shader = inhalerGradient);
    canvas.drawPath(path, _stroke(sw));

    // Aluminum canister top
    final canRect = Rect.fromLTWH(w * 0.40, h * 0.08, w * 0.18, h * 0.14);
    final canRRect = RRect.fromRectAndRadius(canRect, const Radius.circular(3));
    canvas.drawRRect(
      canRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFE2E8F0), Color(0xFF94A3B8)],
        ).createShader(canRect),
    );
    canvas.drawRRect(canRRect, _stroke(sw));

    // Mouthpiece aperture / cap line
    canvas.drawLine(
      Offset(w * 0.76, h * 0.54),
      Offset(w * 0.76, h * 0.78),
      _stroke(sw * 0.8),
    );
  }

  // 9. Injection / Syringe - Crystal-clear barrel, measurement ticks, liquid chamber & bevel needle
  void _drawSyringe(Canvas canvas, Size size, double sw) {
    canvas.save();
    canvas.translate(size.width * 0.5, size.height * 0.5);
    canvas.rotate(math.pi * 0.25);
    canvas.translate(-size.width * 0.5, -size.height * 0.5);

    final w = size.width;
    final h = size.height;

    // Barrel
    final barrelRect = Rect.fromLTWH(w * 0.36, h * 0.28, w * 0.28, h * 0.48);
    canvas.drawRect(
      barrelRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
        ).createShader(barrelRect),
    );
    canvas.drawRect(barrelRect, _stroke(sw));

    // Medicine liquid inside barrel
    final liquidRect = Rect.fromLTWH(w * 0.36, h * 0.44, w * 0.28, h * 0.32);
    canvas.drawRect(
      liquidRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFCA5A5), Color(0xFFEF4444)],
        ).createShader(liquidRect),
    );

    // Graduation tick marks
    final tickPaint = Paint()
      ..color = outlineColor.withValues(alpha: 0.7)
      ..strokeWidth = sw * 0.5;
    for (double y = 0.32; y <= 0.70; y += 0.08) {
      canvas.drawLine(Offset(w * 0.36, h * y), Offset(w * 0.42, h * y), tickPaint);
    }

    // Plunger top flange & rod
    canvas.drawRect(Rect.fromLTWH(w * 0.28, h * 0.12, w * 0.44, h * 0.04), _fill(Colors.white));
    canvas.drawRect(Rect.fromLTWH(w * 0.28, h * 0.12, w * 0.44, h * 0.04), _stroke(sw));
    canvas.drawRect(Rect.fromLTWH(w * 0.47, h * 0.16, w * 0.06, h * 0.12), _fill(const Color(0xFFCBD5E1)));
    canvas.drawRect(Rect.fromLTWH(w * 0.47, h * 0.16, w * 0.06, h * 0.12), _stroke(sw * 0.75));

    // Needle hub & stainless steel needle
    final hubRect = Rect.fromLTWH(w * 0.44, h * 0.76, w * 0.12, h * 0.05);
    canvas.drawRect(hubRect, _fill(const Color(0xFFCBD5E1)));
    canvas.drawRect(hubRect, _stroke(sw));
    canvas.drawLine(
      Offset(w * 0.50, h * 0.81),
      Offset(w * 0.50, h * 0.94),
      _stroke(sw * 0.85),
    );

    canvas.restore();
  }

  // 10. Suppository - Smooth aerodynamic ovule contour with soft lighting
  void _drawSuppository(Canvas canvas, Size size, double sw) {
    final w = size.width;
    final h = size.height;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.88), width: w * 0.44, height: h * 0.12),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final path = Path()
      ..moveTo(w * 0.50, h * 0.18)
      ..cubicTo(w * 0.80, h * 0.38, w * 0.76, h * 0.74, w * 0.64, h * 0.82)
      ..lineTo(w * 0.36, h * 0.82)
      ..cubicTo(w * 0.24, h * 0.74, w * 0.20, h * 0.38, w * 0.50, h * 0.18)
      ..close();

    final gradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFFAF5FF), Color(0xFFE2E8F0)],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(path, Paint()..shader = gradient);
    canvas.drawPath(path, _stroke(sw));

    // Curvature gloss streak
    final hlPath = Path()
      ..moveTo(w * 0.38, h * 0.72)
      ..quadraticBezierTo(w * 0.34, h * 0.48, w * 0.46, h * 0.32);
    canvas.drawPath(
      hlPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.85
        ..strokeCap = StrokeCap.round,
    );
  }

  // 11. Patch / Implant - Transdermal matrix patch with peel corner and breathable micro-mesh
  void _drawPatch(Canvas canvas, Size size, double sw) {
    final w = size.width;
    final h = size.height;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.88), width: w * 0.65, height: h * 0.12),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final rect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.5),
      width: w * 0.66,
      height: h * 0.66,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    // Adhesive matrix background
    final patchGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
    ).createShader(rect);

    canvas.drawRRect(rrect, Paint()..shader = patchGradient);
    canvas.drawRRect(rrect, _stroke(sw));

    // Active drug reservoir core
    final coreRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.5),
      width: w * 0.44,
      height: h * 0.44,
    );
    final coreRRect = RRect.fromRectAndRadius(coreRect, const Radius.circular(5));
    canvas.drawRRect(coreRRect, _fill(Colors.white));
    canvas.drawRRect(coreRRect, _stroke(sw * 0.75));

    // Micro-mesh grid lines inside active core
    final gridPaint = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = sw * 0.5;
    for (double offset = -0.12; offset <= 0.12; offset += 0.08) {
      canvas.drawLine(
        Offset(coreRect.left + 4, coreRect.center.dy + w * offset),
        Offset(coreRect.right - 4, coreRect.center.dy + w * offset),
        gridPaint,
      );
    }
  }

  // 12. Powder - Pharmaceutical foil sachet with tear notch & dispersed granules
  void _drawPowder(Canvas canvas, Size size, double sw) {
    final w = size.width;
    final h = size.height;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.88), width: w * 0.65, height: h * 0.12),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Modern foil packet / stick pack
    final packetRect = Rect.fromLTWH(w * 0.28, h * 0.18, w * 0.44, h * 0.64);
    final packetRRect = RRect.fromRectAndRadius(packetRect, const Radius.circular(5));

    final sachetGradient = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), Color(0xFFE2E8F0), Color(0xFF94A3B8)],
    ).createShader(packetRect);

    canvas.drawRRect(packetRRect, Paint()..shader = sachetGradient);
    canvas.drawRRect(packetRRect, _stroke(sw));

    // Tear notch on left edge
    final notchPath = Path()
      ..moveTo(packetRect.left, packetRect.top + packetRect.height * 0.22)
      ..lineTo(packetRect.left + 5, packetRect.top + packetRect.height * 0.25)
      ..lineTo(packetRect.left, packetRect.top + packetRect.height * 0.28);
    canvas.drawPath(notchPath, _stroke(sw * 0.8));

    // Distinct packet seal banner
    final sealRect = Rect.fromLTWH(packetRect.left, packetRect.top, packetRect.width, packetRect.height * 0.15);
    canvas.drawRect(
      sealRect,
      Paint()
        ..color = const Color(0xFF0F766E).withValues(alpha: 0.85)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(sealRect, _stroke(sw * 0.75));

    // Granular powder dots
    final dotPaint = _fill(outlineColor.withValues(alpha: 0.75));
    canvas.drawCircle(Offset(w * 0.44, h * 0.52), 1.6, dotPaint);
    canvas.drawCircle(Offset(w * 0.56, h * 0.48), 1.4, dotPaint);
    canvas.drawCircle(Offset(w * 0.50, h * 0.60), 1.8, dotPaint);
    canvas.drawCircle(Offset(w * 0.40, h * 0.68), 1.3, dotPaint);
    canvas.drawCircle(Offset(w * 0.58, h * 0.66), 1.6, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _MedicinePainter oldDelegate) => oldDelegate.type != type;
}
