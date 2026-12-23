import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../core/theme.dart';
import '../core/time_utils.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/intelligence_service.dart';
import '../widgets/visual_form_factor_picker.dart';

class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key});

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _doseAmountController = TextEditingController(text: '');
  final _durationController = TextEditingController(text: '14');
  final _instructionsController = TextEditingController(text: 'After meals');
  final _clinicalExplanationController =
      TextEditingController(text: 'Therapeutic course');

  String _doseUnit = 'mg';
  MedicineCategory _selectedCategory = MedicineCategory.other;
  FormFactorType _selectedForm = FormFactorType.capsule;
  final List<TimeOfDay> _scheduleTimes = [];
  bool _highlightAddTimes = false;

  final List<String> _commonUnits = [
    'mg',
    'ml',
    'mcg',
    'IU',
    'puffs',
    'drops',
    'tablets'
  ];

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onNameChanged);
  }

  void _onNameChanged() {
    final suggested = EffectTimingEngine.suggestCategory(_nameController.text);
    if (suggested != MedicineCategory.other &&
        _selectedCategory == MedicineCategory.other) {
      setState(() {
        _selectedCategory = suggested;
      });
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _doseAmountController.dispose();
    _durationController.dispose();
    _instructionsController.dispose();
    _clinicalExplanationController.dispose();
    super.dispose();
  }

  void _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      helpText: 'SELECT INTAKE TIME (AM/PM)',
    );
    if (picked != null) {
      setState(() {
        if (!_scheduleTimes
            .any((t) => t.hour == picked.hour && t.minute == picked.minute)) {
          _scheduleTimes.add(picked);
        }
        _highlightAddTimes = false;
      });
    }
  }

  void _saveMedicine() {
    if (!_formKey.currentState!.validate()) return;

    if (_scheduleTimes.isEmpty) {
      setState(() => _highlightAddTimes = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one daily intake time.'),
          backgroundColor: WelMedTheme.statusLate,
        ),
      );
      return;
    }

    final med = Medicine(
      id: const Uuid().v4(),
      name: _nameController.text.trim(),
      doseAmount: _doseAmountController.text.trim(),
      doseUnit: _doseUnit,
      formVisual: _selectedForm,
      scheduleTimes: _scheduleTimes
          .map((t) =>
              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}')
          .toList(),
      durationDays: int.tryParse(_durationController.text) ?? 14,
      specialInstructions: _instructionsController.text.trim(),
      startDate: DateTime.now(),
      clinicalExplanation: _clinicalExplanationController.text.trim(),
      category: _selectedCategory,
    );

    StorageService().addMedicine(med);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${med.name} to active prescriptions.'),
        backgroundColor: context.welmedPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final hasChanges = _nameController.text.isNotEmpty;
        if (!hasChanges) {
          Navigator.of(context).pop();
          return;
        }
        final shouldPop = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Discard changes?'),
            content: const Text(
                'You have unsaved medication details. Are you sure you want to go back?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(
                    foregroundColor: WelMedTheme.statusLate),
                child: const Text('Discard'),
              ),
            ],
          ),
        );
        if (shouldPop == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Add Medication'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            TextButton(
              onPressed: _saveMedicine,
              child: Text('Save',
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: context.welmedPrimary)),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Refined Visual Form Factor Picker
                    VisualFormFactorPicker(
                      selectedForm: _selectedForm,
                      onFormSelected: (form) =>
                          setState(() => _selectedForm = form),
                    ),
                    const SizedBox(height: 20),

                    // 2. Name & Strength
                    Text('Medicine Name',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextPrimary)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      validator: (val) => val == null || val.trim().isEmpty
                          ? 'Please enter medicine name'
                          : null,
                      decoration: InputDecoration(
                        hintText: 'e.g. Amoxicillin, Metformin, Lisinopril',
                        filled: true,
                        fillColor: context.welmedSurfaceSubtle,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: context.welmedBorder)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Category Picklist (PDF Section 4.1)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Category',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextPrimary)),
                        Text(
                          'On-time window: ${EffectTimingEngine.getOnTimeWindowMinutes(_selectedCategory) != null ? '±${EffectTimingEngine.getOnTimeWindowMinutes(_selectedCategory)}m' : 'PRN (Anytime)'}',
                          style: TextStyle(
                              fontSize: 11,
                              color: context.welmedPrimary,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<MedicineCategory>(
                      initialValue: _selectedCategory,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: context.welmedSurfaceSubtle,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: context.welmedBorder)),
                      ),
                      items: MedicineCategory.values.map((cat) {
                        return DropdownMenuItem(
                          value: cat,
                          child: Text(cat.displayName,
                              style: const TextStyle(fontSize: 13)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Dose & Unit
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Dose Amount',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: context.welmedTextPrimary)),
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: _doseAmountController,
                                textInputAction: TextInputAction.next,
                                keyboardType: TextInputType.text,
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Enter dose';
                                  }
                                  return null;
                                },
                                decoration: InputDecoration(
                                  hintText: '250mg/5ml',
                                  hintStyle: TextStyle(
                                      color:
                                          Colors.black.withValues(alpha: 0.3)),
                                  filled: true,
                                  fillColor: context.welmedSurfaceSubtle,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: context.welmedBorder)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Unit',
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: context.welmedTextPrimary)),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: _doseUnit,
                                decoration: InputDecoration(
                                  filled: true,
                                  fillColor: context.welmedSurfaceSubtle,
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(
                                          color: context.welmedBorder)),
                                ),
                                items: _commonUnits
                                    .map((u) => DropdownMenuItem(
                                        value: u, child: Text(u)))
                                    .toList(),
                                onChanged: (val) =>
                                    setState(() => _doseUnit = val ?? 'mg'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Duration
                    Text('Course Duration (Days)',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextPrimary)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _durationController,
                      textInputAction: TextInputAction.next,
                      keyboardType: TextInputType.number,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Enter duration';
                        }
                        final n = int.tryParse(val);
                        if (n == null || n <= 0) {
                          return 'Enter valid days';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        hintText: '14',
                        helperText:
                            'Course moves to Archived after duration elapses to preserve history',
                        filled: true,
                        fillColor: context.welmedSurfaceSubtle,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: context.welmedBorder)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Schedule Times
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Daily Schedule Times',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w600)),
                        Container(
                          padding: _highlightAddTimes ? const EdgeInsets.symmetric(horizontal: 4) : null,
                          decoration: _highlightAddTimes ? BoxDecoration(color: Colors.red.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red)) : null,
                          child: TextButton.icon(
                            onPressed: _addTime,
                            icon: Icon(Icons.add,
                                size: 16, color: _highlightAddTimes ? Colors.red : WelMedTheme.primaryMaroon),
                            label: Text('Add Time',
                                style: TextStyle(
                                    color: _highlightAddTimes ? Colors.red : WelMedTheme.primaryMaroon,
                                    fontSize: 13)),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _scheduleTimes.isEmpty
                          ? [
                              Chip(
                                backgroundColor: context.isDark ? Colors.white10 : Colors.white.withValues(alpha: 0.5),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side: BorderSide(
                                        color: context.welmedBorder)),
                                label: Text('8:00 AM',
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: context.welmedTextMuted)),
                                avatar: Icon(Icons.access_time, size: 14, color: context.welmedTextMuted),
                              )
                            ]
                          : _scheduleTimes.map((t) {
                              return Chip(
                            label: Text(TimeUtils.formatTimeOfDay(t),
                                style: TextStyle(
                                    fontWeight: FontWeight.bold, color: context.welmedTextPrimary)),
                            backgroundColor: context.welmedSurfaceSubtle,
                            deleteIcon: const Icon(Icons.cancel, size: 16),
                            onDeleted: () =>
                                setState(() => _scheduleTimes.remove(t)),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 16),

                    // Special Instructions
                    Text('Special Instructions',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextPrimary)),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _instructionsController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText:
                            'e.g. With food / after meals / avoid alcohol / bedtime only',
                        filled: true,
                        fillColor: context.welmedSurfaceSubtle,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                BorderSide(color: context.welmedBorder)),
                      ),
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton(
                      onPressed: _saveMedicine,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.welmedPrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Save to Active Medicines',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
