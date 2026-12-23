import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/intelligence_service.dart';
import '../services/notification_service.dart';

class DoseDetailModal extends StatefulWidget {
  final Medicine medicine;
  final DateTime scheduledTime;
  final DoseStatus initialStatus;

  const DoseDetailModal({
    super.key,
    required this.medicine,
    required this.scheduledTime,
    this.initialStatus = DoseStatus.taken,
  });

  @override
  State<DoseDetailModal> createState() => _DoseDetailModalState();
}

class _DoseDetailModalState extends State<DoseDetailModal> {
  late DateTime _recordedTime;
  late DoseStatus _status;
  final TextEditingController _notesController = TextEditingController();
  int? _feelingScore = 4; // Default Good (4/5)
  bool _showFeelingLayer = false;

  @override
  void initState() {
    super.initState();
    _recordedTime = DateTime.now();
    _status = widget.initialStatus;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _recordedTime,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_recordedTime),
    );
    if (pickedTime == null || !mounted) return;

    setState(() {
      _recordedTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _onSave() {
    if (_status == DoseStatus.taken && !_showFeelingLayer) {
      final storage = StorageService();
      final lastPrompt = storage.doseRecords
          .where((r) => r.medicineId == widget.medicine.id && r.feelingScore != null)
          .map((r) => r.recordedTime)
          .fold<DateTime?>(null, (prev, curr) => prev == null || curr.isAfter(prev) ? curr : prev);

      final shouldPrompt = EffectTimingEngine.shouldPromptFeelingCheck(
        category: widget.medicine.category,
        lastPromptTime: lastPrompt,
        now: DateTime.now(),
      );

      if (shouldPrompt) {
        setState(() {
          _showFeelingLayer = true;
        });
        return;
      }
    }

    _commitRecord();
  }

  void _commitRecord() {
    final storage = StorageService();
    storage.logDose(
      medicineId: widget.medicine.id,
      scheduledTime: widget.scheduledTime,
      recordedTime: _recordedTime,
      status: _status,
      notes: _notesController.text.trim(),
      feelingScore: _status == DoseStatus.taken ? _feelingScore : null,
    );

    // Trigger streak milestone check immediately
    if (_status == DoseStatus.taken || _status == DoseStatus.late) {
      NotificationService().evaluateStreakMilestone(storage);
    }

    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_status == DoseStatus.taken
            ? '✓ ${widget.medicine.name} logged — great job staying on track!'
            : _status == DoseStatus.late
                ? '${widget.medicine.name} logged as late — logging it still matters!'
                : '${widget.medicine.name} marked as skipped — noted for your records.'),
        backgroundColor: context.welmedPrimary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLowEnd = StorageService().lowEndDeviceMode;
    final dialogContent = Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: WelMedTheme.surface,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LOG ENTRY',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                            color: context.welmedPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.medicine.name,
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
                const SizedBox(height: 16),

                if (!_showFeelingLayer) ...[
                  // Recorded Time field (editable)
                  InkWell(
                    onTap: _pickDateTime,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: context.welmedSurfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.welmedBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time_rounded, size: 20, color: context.welmedPrimary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Recorded Time',
                                  style: TextStyle(fontSize: 11, color: context.welmedTextMuted),
                                ),
                                Text(
                                  DateFormat('EEEE, MMM d — h:mm a').format(_recordedTime),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: context.welmedTextPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.edit_calendar, size: 18, color: context.welmedTextMuted),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Dose Status Toggle (TAKEN / LATE / SKIPPED)
                  Text(
                    'Dose Status',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _statusButton(DoseStatus.taken, 'TAKEN', WelMedTheme.statusTaken),
                      const SizedBox(width: 8),
                      _statusButton(DoseStatus.late, 'LATE', WelMedTheme.statusLate),
                      const SizedBox(width: 8),
                      _statusButton(DoseStatus.skipped, 'SKIPPED', WelMedTheme.statusSkipped),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Clinical Notes
                  Text(
                    'Clinical Notes & Observations',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.welmedTextSecondary),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    style: TextStyle(fontSize: 14, color: context.welmedTextPrimary),
                    decoration: InputDecoration(
                      hintText: 'Add observations, symptoms, or side effects noticed...',
                      hintStyle: TextStyle(color: context.welmedTextMuted, fontSize: 13),
                      filled: true,
                      fillColor: context.welmedSurfaceSubtle,
                      contentPadding: const EdgeInsets.all(12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: context.welmedBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: context.welmedBorder),
                      ),
                    ),
                  ),
                ] else ...[
                  // The Feeling Layer (Step 4 - Post-Dose Feedback)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.welmedSurfaceSubtle,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: context.welmedBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.favorite_rounded, color: context.welmedPrimary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'How are you feeling?',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.welmedTextPrimary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Capturing this builds a correlation map for your doctor.',
                          style: TextStyle(fontSize: 12, color: context.welmedTextSecondary),
                        ),
                        const SizedBox(height: 16),
                        // 1 to 5 scale chips
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _feelingChip(5, 'Optimal / Great', Icons.sentiment_very_satisfied, Colors.green),
                            _feelingChip(4, 'Good', Icons.sentiment_satisfied, Colors.teal),
                            _feelingChip(3, 'Neutral', Icons.sentiment_neutral, Colors.amber),
                            _feelingChip(2, 'Tired / Headache', Icons.sentiment_dissatisfied, Colors.orange),
                            _feelingChip(1, 'Nauseous / Dizzy', Icons.sentiment_very_dissatisfied, Colors.red),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text('Discard', style: TextStyle(color: context.welmedTextSecondary)),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _onSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.welmedPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                      child: Text(
                        _showFeelingLayer ? 'Confirm Record' : 'Save Dose Record',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      if (isLowEnd) {
        return dialogContent;
      }

      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: dialogContent,
      );
    }

  Widget _statusButton(DoseStatus status, String label, Color activeColor) {
    final isSelected = _status == status;
    return Expanded(
      child: Semantics(
        selected: isSelected,
        label: 'Status: $label',
        button: true,
        child: InkWell(
          onTap: () => setState(() => _status = status),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: isSelected ? activeColor : context.welmedSurfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? activeColor : context.welmedBorder,
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : context.welmedTextSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _feelingChip(int score, String label, IconData icon, Color color) {
    final isSelected = _feelingScore == score;
    return Semantics(
      selected: isSelected,
      label: 'Feeling: $label, score $score of 5',
      child: ChoiceChip(
        avatar: Icon(icon, size: 18, color: isSelected ? Colors.white : color),
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          if (selected) setState(() => _feelingScore = score);
        },
        selectedColor: context.welmedPrimary,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : context.welmedTextPrimary,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 12,
        ),
        backgroundColor: WelMedTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isSelected ? context.welmedPrimary : context.welmedBorder,
          ),
        ),
      ),
    );
  }
}
