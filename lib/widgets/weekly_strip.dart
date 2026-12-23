import 'package:flutter/material.dart';
import '../core/theme.dart';

class WeeklyStrip extends StatelessWidget {
  final List<bool?> dayStatus; // 7 days: true=taken, false=missed, null=upcoming
  final int currentDayIndex; // 0=Mon ... 6=Sun

  const WeeklyStrip({
    super.key,
    required this.dayStatus,
    this.currentDayIndex = 3,
  });

  static const List<String> _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const List<String> _dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final isToday = index == currentDayIndex;
        final status = index < dayStatus.length ? dayStatus[index] : null;

        Color dotColor;
        Widget indicator;

        if (status == true) {
          dotColor = WelMedTheme.statusTaken;
          indicator = const Icon(Icons.check, size: 16, color: Colors.white);
        } else if (status == false) {
          dotColor = WelMedTheme.statusLate;
          indicator = const Icon(Icons.close, size: 16, color: Colors.white);
        } else {
          dotColor = context.welmedBorder;
          indicator = Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isToday ? context.welmedPrimary : context.welmedTextMuted,
            ),
          );
        }

        return Semantics(
          label: '${_dayNames[index]}: ${status == true ? 'Taken' : status == false ? 'Missed' : 'Upcoming'}',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _dayLetters[index],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.w600,
                  color: isToday ? context.welmedPrimary : context.welmedTextSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: status != null ? dotColor : context.welmedSurfaceSubtle,
                  border: Border.all(
                    color: isToday ? context.welmedPrimary : context.welmedBorder,
                    width: isToday ? 2.0 : 1.0,
                  ),
                ),
                child: Center(child: indicator),
              ),
            ],
          ),
        );
      }),
    );
  }
}
