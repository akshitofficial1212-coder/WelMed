import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:welmed/services/notification_service.dart';
import 'package:welmed/widgets/notification_banner.dart';

void main() {
  testWidgets('NotificationBanner shows, toggles expand/collapse, and views', (tester) async {
    bool viewed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return Center(
                child: ElevatedButton(
                  onPressed: () {
                    NotificationBannerManager.show(
                      context,
                      title: 'Daily Summary: Complete',
                      message:
                          'All 4 scheduled doses logged today. Your adherence routine is perfectly consistent. Clean day. Rest well.',
                      type: WelMedNotificationType.dailySummary,
                      onView: () {
                        viewed = true;
                      },
                    );
                  },
                  child: const Text('Show Banner'),
                ),
              );
            },
          ),
        ),
      ),
    );

    // Tap to show banner
    await tester.tap(find.text('Show Banner'));
    await tester.pumpAndSettle();

    // Verify title and message are visible
    expect(find.text('Daily Summary: Complete'), findsOneWidget);
    expect(
      find.text(
        'All 4 scheduled doses logged today. Your adherence routine is perfectly consistent. Clean day. Rest well.',
      ),
      findsOneWidget,
    );

    // Verify chevron button is present (initial tooltip: 'Show more')
    final expandBtn = find.byTooltip('Show more');
    expect(expandBtn, findsOneWidget);

    // Tap chevron to toggle and expand full description
    await tester.tap(expandBtn);
    await tester.pumpAndSettle();

    // Chevron tooltip should now be 'Show less'
    final collapseBtn = find.byTooltip('Show less');
    expect(collapseBtn, findsOneWidget);

    // Tap collapse button to toggle back
    await tester.tap(collapseBtn);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Show more'), findsOneWidget);

    // Tap VIEW button
    final viewBtn = find.text('VIEW');
    expect(viewBtn, findsOneWidget);
    await tester.tap(viewBtn);
    await tester.pumpAndSettle();

    expect(viewed, isTrue);

    // Banner should be dismissed
    expect(find.text('Daily Summary: Complete'), findsNothing);
  });
}
