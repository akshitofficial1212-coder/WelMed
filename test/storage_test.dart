import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:welmed/models/models.dart';
import 'package:welmed/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Test StorageService addMedicines and onboarding persistence', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    final testMed = Medicine(
      id: 'm-1',
      name: 'Amoxicillin',
      doseAmount: '500',
      doseUnit: 'mg',
      formVisual: FormFactorType.capsule,
      scheduleTimes: ['08:00', '20:00'],
      durationDays: 7,
      specialInstructions: 'After food',
      startDate: DateTime.now(),
    );

    await storage.addMedicines([testMed]);
    expect(storage.medicines.length, 1);
    expect(storage.medicines.first.name, 'Amoxicillin');

    await storage.completeOnboarding();
    expect(storage.hasCompletedOnboarding, true);
  });
}
