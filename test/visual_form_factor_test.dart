import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:welmed/models/models.dart';
import 'package:welmed/widgets/medicine_visual_widget.dart';
import 'package:welmed/widgets/visual_form_factor_picker.dart';

void main() {
  testWidgets('MedicineVisualWidget renders all FormFactorType values without error',
      (tester) async {
    for (final type in FormFactorType.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: MedicineVisualWidget(type: type, size: 48),
            ),
          ),
        ),
      );
      expect(find.byType(MedicineVisualWidget), findsOneWidget);
    }
  });

  testWidgets('VisualFormFactorPicker renders items and invokes callback on selection',
      (tester) async {
    FormFactorType selected = FormFactorType.tabletRegular;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return VisualFormFactorPicker(
                selectedForm: selected,
                onFormSelected: (form) {
                  setState(() => selected = form);
                },
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('VISUAL FORM FACTOR'), findsOneWidget);
    expect(find.text('Capsule'), findsOneWidget);

    // Tap on Capsule
    await tester.tap(find.text('Capsule'));
    await tester.pumpAndSettle();

    expect(selected, FormFactorType.capsule);
  });
}
