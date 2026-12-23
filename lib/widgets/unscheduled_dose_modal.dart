import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/storage_service.dart';

class UnscheduledDoseModal extends StatefulWidget {
  const UnscheduledDoseModal({super.key});

  @override
  State<UnscheduledDoseModal> createState() => _UnscheduledDoseModalState();
}

class _UnscheduledDoseModalState extends State<UnscheduledDoseModal> {
  String? _selectedMedicineId;
  final DateTime _takenTime = DateTime.now();
  final TextEditingController _notesController = TextEditingController();
  final int _feelingScore = 4;

  @override
  void initState() {
    super.initState();
    final active = StorageService().activeMedicines;
    if (active.isNotEmpty) {
      _selectedMedicineId = active.first.id;
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (_selectedMedicineId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a medicine.')),
      );
      return;
    }

    StorageService().logDose(
      medicineId: _selectedMedicineId!,
      scheduledTime: _takenTime,
      recordedTime: _takenTime,
      status: DoseStatus.taken,
      notes: _notesController.text.trim().isEmpty ? 'Unscheduled / As-needed intake' : _notesController.text.trim(),
      feelingScore: _feelingScore,
      isUnscheduled: true,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('✓ Extra dose logged — your record is up to date!'),
        backgroundColor: WelMedTheme.statusTaken,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final medicines = StorageService().activeMedicines;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AS-NEEDED INTAKE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                          color: context.welmedPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Log Unscheduled Dose',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: context.welmedTextPrimary,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: context.welmedTextSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: WelMedTheme.sanctuaryTeal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: WelMedTheme.sanctuaryTeal.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 18, color: WelMedTheme.sanctuaryTeal),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'It\'s okay to take doses outside your schedule — logging helps your doctor understand your needs.',
                        style: TextStyle(fontSize: 12, color: context.welmedTextSecondary, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),

              Text(
                'Select Medicine',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _selectedMedicineId,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  filled: true,
                  fillColor: context.welmedSurfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.welmedBorder),
                  ),
                ),
                hint: Text('Choose medication...', style: TextStyle(fontSize: 13, color: context.welmedTextMuted)),
                items: medicines.map((m) {
                  return DropdownMenuItem(
                    value: m.id,
                    child: Text('${m.name} (${m.fullDose})', style: TextStyle(fontSize: 13, color: context.welmedTextPrimary)),
                  );
                }).toList(),
                onChanged: (val) => setState(() => _selectedMedicineId = val),
              ),
              const SizedBox(height: 16),

              Text(
                'Intake Time',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: context.welmedSurfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.welmedBorder),
                ),
                child: Row(
                  children: [
                    Icon(Icons.alarm, size: 18, color: context.welmedPrimary),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('h:mm a (Just now)').format(_takenTime),
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: context.welmedTextPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Reason / Notes',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 2,
                style: TextStyle(fontSize: 14, color: context.welmedTextPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Flare-up, taken early due to flight travel, extra pain dose...',
                  hintStyle: TextStyle(color: context.welmedTextMuted, fontSize: 13),
                  filled: true,
                  fillColor: context.welmedSurfaceSubtle,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.welmedBorder),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TextStyle(color: context.welmedTextSecondary)),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.welmedPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    child: const Text('Record Dose', style: TextStyle(fontWeight: FontWeight.bold)),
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
