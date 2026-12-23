import 'package:flutter/material.dart';
import '../core/theme.dart';

class AdherenceRing extends StatelessWidget {
  final double score; // 0.0 to 100.0
  final double size;
  final double strokeWidth;
  final bool showLabel;

  const AdherenceRing({
    super.key,
    required this.score,
    this.size = 110.0,
    this.strokeWidth = 10.0,
    this.showLabel = true,
  });

  String get tierLabel {
    if (score >= 85) return 'EXCELLENT';
    if (score >= 70) return 'GOOD';
    return 'NEEDS ATTENTION';
  }

  Color get scoreColor {
    if (score >= 85) return WelMedTheme.statusTaken;
    if (score >= 70) return const Color(0xFF0284C7); // Blue
    return WelMedTheme.statusLate;
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Semantics(
        label: 'Adherence score: ${score.toInt()} percent',
        child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                value: (score / 100.0).clamp(0.0, 1.0),
                strokeWidth: strokeWidth,
                backgroundColor: context.welmedBorder,
                valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                strokeCap: StrokeCap.round,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${score.toInt()}%',
                  style: TextStyle(
                    fontSize: size * 0.28,
                    fontWeight: FontWeight.bold,
                    color: context.welmedTextPrimary,
                    letterSpacing: -1,
                  ),
                ),
                if (showLabel)
                  Text(
                    tierLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: size * 0.09,
                      fontWeight: FontWeight.w700,
                      color: scoreColor,
                      letterSpacing: 0.5,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
}
