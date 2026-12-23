import 'package:flutter/material.dart';
import '../core/theme.dart';

class AdherenceHeatmap extends StatelessWidget {
  final List<double> dailyAdherenceScores; // 90 items: 1.0=full, 0.0=missed, 0.5=partial
  final String percentileText;

  const AdherenceHeatmap({
    super.key,
    required this.dailyAdherenceScores,
    this.percentileText = 'Your consistency is higher than 88% of patients.',
  });

  Color _getCellColor(double value) {
    if (value >= 0.99) return const Color(0xFF15803D); // Full taken - dark emerald
    if (value >= 0.5) return const Color(0xFF4ADE80); // Partial taken - light green
    if (value > 0.0) return const Color(0xFFF87171); // Missed some - light red
    return const Color(0xFF991B1B); // Missed all - red brown
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Semantics(
        label: 'Adherence heatmap: ${dailyAdherenceScores.length} days tracked',
        child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.welmedSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.welmedBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '90-Day Adherence Map',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: context.welmedTextPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.welmedPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Rolling 90 Days',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.welmedPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 90 cells grid (approx 13 columns x 7 rows)
            ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  const columns = 13;
                  final cellSize = ((constraints.maxWidth - (columns - 1) * 4) / columns).clamp(10.0, 22.0);

                  return Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: List.generate(
                      dailyAdherenceScores.length.clamp(0, 91),
                      (index) {
                        final score = dailyAdherenceScores[index];
                        return Tooltip(
                          message: 'Day ${index + 1}: ${(score * 100).toInt()}% adherence',
                          child: Container(
                            width: cellSize,
                            height: cellSize,
                            decoration: BoxDecoration(
                              color: _getCellColor(score),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            // Legend & Percentile
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF991B1B),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('MISSED', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.welmedTextSecondary)),
                    const SizedBox(width: 14),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: const Color(0xFF15803D),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('FULL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.welmedTextSecondary)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.welmedSurfaceSubtle,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.insights, size: 16, color: context.welmedPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      percentileText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: context.welmedTextPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
}
