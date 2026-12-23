import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/storage_service.dart';

class AskDoctorModal extends StatefulWidget {
  const AskDoctorModal({super.key});

  @override
  State<AskDoctorModal> createState() => _AskDoctorModalState();
}

class _AskDoctorModalState extends State<AskDoctorModal> {
  QuestionType _selectedType = QuestionType.quickQuestion;
  String? _selectedMedicineId;
  final TextEditingController _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _onSave() {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an observation or question.')),
      );
      return;
    }

    StorageService().addQuestion(
      type: _selectedType,
      medicineId: _selectedMedicineId,
      text: text,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Note saved for your next doctor consultation.'),
        backgroundColor: context.welmedPrimary,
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
                        'CONSULTATION NOTE',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                          color: context.welmedPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ask My Doctor',
                        style: TextStyle(
                          fontSize: 20,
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
              const SizedBox(height: 6),
              Text(
                'Capture in-the-moment questions or symptoms so you never forget them at your next visit.',
                style: TextStyle(fontSize: 12, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 16),

              // Entry Type Chips
              Text(
                'Category',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: QuestionType.values.map((type) {
                  final isSelected = _selectedType == type;
                  return ChoiceChip(
                    label: Text(type.label),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) setState(() => _selectedType = type);
                    },
                    selectedColor: context.welmedPrimary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : context.welmedTextPrimary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 11,
                    ),
                    backgroundColor: context.welmedSurfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: isSelected ? context.welmedPrimary : context.welmedBorder,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Medicine Tag (Optional)
              Text(
                'Related Medicine (Optional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: _selectedMedicineId,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  filled: true,
                  fillColor: context.welmedSurfaceSubtle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.welmedBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.welmedBorder),
                  ),
                ),
                hint: Text('General / None', style: TextStyle(fontSize: 13, color: context.welmedTextMuted)),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('General / Non-specific', style: TextStyle(fontSize: 13)),
                  ),
                  ...medicines.map(
                    (m) => DropdownMenuItem<String?>(
                      value: m.id,
                      child: Text('${m.name} (${m.fullDose})', style: TextStyle(fontSize: 13, color: context.welmedTextPrimary)),
                    ),
                  ),
                ],
                onChanged: (val) => setState(() => _selectedMedicineId = val),
              ),
              const SizedBox(height: 16),

              // Text Area
              Text(
                'Observation or Question',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _textController,
                maxLines: 4,
                style: TextStyle(fontSize: 14, color: context.welmedTextPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g., Felt dizzy 30 mins after dose, or is it okay to take with dairy?',
                  hintStyle: TextStyle(color: context.welmedTextMuted, fontSize: 13),
                  filled: true,
                  fillColor: context.welmedSurfaceSubtle,
                  contentPadding: const EdgeInsets.all(12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.welmedBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: context.welmedBorder),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TextStyle(color: context.welmedTextSecondary)),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.welmedPrimary,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    child: const Text('Save Note', style: TextStyle(fontWeight: FontWeight.bold)),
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
