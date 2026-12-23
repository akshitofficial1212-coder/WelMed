import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:welmed/models/models.dart';
import 'package:welmed/services/storage_service.dart';
import 'package:welmed/screens/home_screen.dart';
import 'package:welmed/screens/overall_screen.dart';
import 'package:welmed/screens/checklist_screen.dart';
import 'package:welmed/screens/settings_screen.dart';
import 'package:welmed/screens/dose_score_detail_screen.dart';
import 'package:welmed/widgets/unscheduled_dose_modal.dart';
import 'package:welmed/widgets/ask_doctor_modal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();
    await storage.resetToDefaults();
  });

  group('Vigorous Screen & UI Stress Tests', () {
    testWidgets('1. Empty State Stress Test: All main screens with 0 medicines & records', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1.1 Home Screen Empty State
      await tester.pumpWidget(
        MaterialApp(home: HomeScreen(onNavigateToChecklist: () {})),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed on HomeScreen');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Add medications to begin tracking compliance'), findsOneWidget);
      expect(find.text('No Medications Added Yet'), findsOneWidget);

      // 1.2 Checklist Screen Empty State
      await tester.pumpWidget(
        const MaterialApp(home: ChecklistScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed on ChecklistScreen');
      expect(find.byType(ChecklistScreen), findsOneWidget);
      expect(find.text('No Active Medications'), findsOneWidget);
      expect(find.text('NO DOSES'), findsOneWidget);

      // 1.3 Overall Screen Empty State
      await tester.pumpWidget(
        const MaterialApp(home: OverallScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed on OverallScreen');
      expect(find.byType(OverallScreen), findsOneWidget);
      expect(find.text('No Active Medications'), findsOneWidget);
      expect(find.text('Add your medication to view personalized guidance and adherence trends.'), findsOneWidget);

      // 1.4 Dose Score Detail Screen Empty State
      await tester.pumpWidget(
        const MaterialApp(home: DoseScoreDetailScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed on DoseScoreDetailScreen');
      expect(find.byType(DoseScoreDetailScreen), findsOneWidget);

      // 1.5 Settings Screen Empty State
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed on SettingsScreen');
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Settings & Menu'), findsOneWidget);
      expect(find.text('WelMed Health'), findsOneWidget);
    });

    testWidgets('2. Adversarial Text & Layout Stress Test (break-ui standards)', (tester) async {
      // Stress test with extremely tight viewport (small screen 320x568)
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final storage = StorageService();

      // Compound adversarial medicine with extreme character lengths & unicode
      final extremeMed = Medicine(
        id: 'adversarial-med-1',
        name: 'Supercalifragilisticexpialidocious Long Compound Name Antibiotic Clavulanate Extended Release Suspension',
        doseAmount: '999999',
        doseUnit: 'tablets',
        formVisual: FormFactorType.inhalerAerosol,
        scheduleTimes: ['00:00', '12:00', '23:59'],
        durationDays: 3650,
        specialInstructions: 'With a full glass of cold water ⚠️ do not crush or chew before bedtime',
        startDate: DateTime.now().subtract(const Duration(days: 100)),
        clinicalExplanation: 'High-dose prolonged therapeutic course to prevent secondary resistant strain re-emergence in chronic systemic infection.',
        category: MedicineCategory.infectionAntibiotic,
      );

      // Short-name medicine edge case
      final shortMed = Medicine(
        id: 'adversarial-med-2',
        name: 'A',
        doseAmount: '1',
        doseUnit: 'mg',
        formVisual: FormFactorType.drops,
        scheduleTimes: ['08:00'],
        durationDays: 1,
        specialInstructions: '',
        startDate: DateTime.now(),
        category: MedicineCategory.other,
      );

      await storage.addMedicines([extremeMed, shortMed]);
      storage.patient = PatientProfile(
        uuid: 'test-patient-uuid-1',
        name: 'Dr. Aleksandra Wiśniewska-Kowalczyk von Hohenzollern the Third',
        doctorName: 'Dr. Johnathan Smith-Wellington',
        doctorCode: 'DOC-EXTREME-9999',
        medicalAdvice: 'Ensure hydration > 3L daily. 🔬 Monitor serum levels weekly at hospital laboratory. Contact immediately if rash appears! 🚨',
      );

      // Pump Home Screen with adversarial data
      await tester.pumpWidget(
        MaterialApp(home: HomeScreen(onNavigateToChecklist: () {})),
      );
      await tester.pumpAndSettle();

      // Ensure no layout crashes or unhandled exceptions occurred
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Supercalifragilisticexpialidocious'), findsWidgets);
      expect(find.text('A'), findsWidgets);

      // Pump Checklist Screen
      await tester.pumpWidget(
        const MaterialApp(home: ChecklistScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Pump Overall Screen
      await tester.pumpWidget(
        const MaterialApp(home: OverallScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Pump Settings Screen
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Dr. Aleksandra Wiśniewska-Kowalczyk'), findsOneWidget);
    });

    testWidgets('3. High-Density Stress Test: 30 medicines with 100 historical doses', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final storage = StorageService();
      final List<Medicine> denseMeds = [];
      final now = DateTime.now();

      for (int i = 1; i <= 30; i++) {
        denseMeds.add(
          Medicine(
            id: 'dense-med-$i',
            name: 'Medication Variant $i',
            doseAmount: '${i * 10}',
            doseUnit: 'mg',
            formVisual: FormFactorType.values[i % FormFactorType.values.length],
            scheduleTimes: ['${(i % 24).toString().padLeft(2, '0')}:00'],
            durationDays: 30,
            specialInstructions: i % 2 == 0 ? 'After food' : 'Before food',
            startDate: now.subtract(Duration(days: i)),
            category: MedicineCategory.values[i % MedicineCategory.values.length],
          ),
        );
      }
      await storage.addMedicines(denseMeds);

      // Generate 100 dose records
      for (int i = 0; i < 100; i++) {
        final med = denseMeds[i % denseMeds.length];
        storage.logDose(
          medicineId: med.id,
          scheduledTime: now.subtract(Duration(hours: i * 3)),
          recordedTime: now.subtract(Duration(hours: i * 3, minutes: -5)),
          status: i % 5 == 0 ? DoseStatus.late : (i % 7 == 0 ? DoseStatus.skipped : DoseStatus.taken),
          notes: 'Batch log dose #$i',
        );
      }

      // Render Checklist Screen
      await tester.pumpWidget(
        const MaterialApp(home: ChecklistScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Scroll vigorously down
      await tester.fling(find.byType(SingleChildScrollView), const Offset(0, -600), 1000);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Render Overall Screen Heatmap & Grade
      await tester.pumpWidget(
        const MaterialApp(home: OverallScreen()),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Overall Performance'), findsOneWidget);
    });

    testWidgets('4. Modals & Interactive Edge Cases Stress Test', (tester) async {
      final storage = StorageService();
      final testMed = Medicine(
        id: 'modal-test-med',
        name: 'Metformin XR',
        doseAmount: '500',
        doseUnit: 'mg',
        formVisual: FormFactorType.tabletOval,
        scheduleTimes: ['09:00', '21:00'],
        durationDays: 30,
        specialInstructions: 'With dinner',
        startDate: DateTime.now(),
        category: MedicineCategory.diabetes,
      );
      await storage.addMedicines([testMed]);

      // 4.1 Unscheduled Dose Modal hosted in showDialog
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showDialog(
                    context: ctx, builder: (_) => const UnscheduledDoseModal()),
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      expect(find.text('AS-NEEDED INTAKE'), findsOneWidget);
      expect(find.text('Reason / Notes'), findsOneWidget);

      // Fill in notes and save
      await tester.enterText(
          find.byType(TextField), 'Felt mild headache, took extra dose early');
      await tester.ensureVisible(find.text('Record Dose'));
      await tester.tap(find.text('Record Dose'));
      await tester.pumpAndSettle();

      expect(storage.doseRecords.isNotEmpty, isTrue);
      expect(storage.doseRecords.last.clinicalNotes,
          contains('Felt mild headache'));

      // 4.2 Ask Doctor Modal hosted in showDialog
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showDialog(
                    context: ctx, builder: (_) => const AskDoctorModal()),
                child: const Text('Open Ask Doctor'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Ask Doctor'));
      await tester.pumpAndSettle();

      expect(find.text('CONSULTATION NOTE'), findsOneWidget);
      expect(find.text('Ask My Doctor'), findsOneWidget);

      await tester.enterText(
          find.byType(TextField), 'Can I take this medicine with warm milk?');
      await tester.ensureVisible(find.text('Save Note'));
      await tester.tap(find.text('Save Note'));
      await tester.pumpAndSettle();

      expect(storage.questions.isNotEmpty, isTrue);
      expect(storage.questions.last.text,
          'Can I take this medicine with warm milk?');
    });
  });
}
