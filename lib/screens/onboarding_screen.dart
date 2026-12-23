import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/theme.dart';
import '../core/time_utils.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../services/supabase_service.dart';
import '../services/intelligence_service.dart';
import '../widgets/sanctuary_background.dart';
import '../widgets/glass_panel.dart';
import '../widgets/medicine_visual_widget.dart';
import '../widgets/visual_form_factor_picker.dart';
import 'main_navigation_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameController = TextEditingController();
  final _securityCodeController = TextEditingController();
  bool _isVerifying = false;
  bool _codeVerified = false;
  String? _codeError;
  DoctorLookupResult? _fetchedDoctor;

  final List<Medicine> _addedMedicines = [];

  @override
  void dispose() {
    _nameController.dispose();
    _securityCodeController.dispose();
    super.dispose();
  }

  Future<void> _verifyCode() async {
    final code = _securityCodeController.text.trim();
    if (code.isEmpty) return;

    setState(() {
      _isVerifying = true;
      _codeError = null;
    });

    try {
      final result = await SupabaseService.lookupSecurityCode(code);
      if (result != null) {
        setState(() {
          _codeVerified = true;
          _fetchedDoctor = result;
        });
      } else {
        setState(() {
          _codeError =
              'This security code is unavailable. Please check with your doctor.';
        });
      }
    } catch (e) {
      setState(() {
        _codeError =
            'This security code is unavailable. Please check with your doctor.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _completeOnboarding() async {
    final storage = StorageService();

    if (_addedMedicines.isNotEmpty) {
      await storage.addMedicines(_addedMedicines);
    }

    storage.patient = PatientProfile(
      uuid: storage.patient.uuid,
      name: _nameController.text.trim().isEmpty
          ? 'Asha Patel'
          : _nameController.text.trim(),
      doctorName: _codeVerified && _fetchedDoctor != null
          ? _fetchedDoctor!.doctorDisplayName
          : '',
      doctorCode: _codeVerified ? _securityCodeController.text.trim() : '',
      medicalAdvice: _codeVerified && _fetchedDoctor != null
          ? _fetchedDoctor!.generalInsight
          : '',
      googleReviewUrl: _codeVerified && _fetchedDoctor != null
          ? _fetchedDoctor!.googleReviewUrl
          : '',
      clinicName: _codeVerified && _fetchedDoctor != null
          ? (_fetchedDoctor!.clinicName ?? '')
          : '',
      hasFetchedFromServer: _codeVerified,
    );

    storage.toggleCriticalAlerts(true);
    storage.toggleNotifications(true);

    if (!storage.activationTracked) {
      await SupabaseService.trackAppActivation();
      await storage.markActivationTracked();
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  /// Completes onboarding directly.
  void _onNextPressed() {
    _completeOnboarding();
  }

  void _showAddMedicineSheet({Medicine? editMed}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddMedicineSheet(
          initialMedicine: editMed,
          onSave: (med) {
            setState(() {
              if (editMed != null) {
                final idx =
                    _addedMedicines.indexWhere((m) => m.id == editMed.id);
                if (idx != -1) {
                  _addedMedicines[idx] = med;
                } else {
                  _addedMedicines.add(med);
                }
              } else {
                _addedMedicines.add(med);
              }
            });
          }),
    );
  }

  void _removeLastMedicine() {
    if (_addedMedicines.isNotEmpty) {
      setState(() {
        final removed = _addedMedicines.removeLast();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed ${removed.name}'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: WelMedTheme.statusLate,
            duration: const Duration(seconds: 2),
          ),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateFormat('MMM d').format(DateTime.now()).toUpperCase();
    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SizedBox.expand(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Stack(
                children: [
                  SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(
                          left: 24, right: 24, top: 24, bottom: 140),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                        // Centrally Aligned Header Logo & Title
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: WelMedTheme.border,
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/logo.png',
                                    cacheWidth: 140,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'WelMed',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                  color: WelMedTheme.primaryMaroon,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  color: WelMedTheme.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  today,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.1,
                                    color: context.welmedTextPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Welcome Editorial
                        const Text(
                          'WELMED HEALTH',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2.0,
                            color: WelMedTheme.primaryMaroon,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Welcome!',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.5,
                            color: context.welmedTextPrimary,
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'You and your data are safe. We’re here to help you manage your health with clarity and calm.',
                          style: TextStyle(
                            fontSize: 16,
                            color: context.welmedTextSecondary,
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Patient Info Bento Grid
                        GlassPanel(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildFieldLabel('YOUR NAME'),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 2),
                                decoration: BoxDecoration(
                                  color: context.isDark ? Colors.white.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: WelMedTheme.border
                                          .withValues(alpha: 0.6)),
                                ),
                                child: TextField(
                                  controller: _nameController,
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: context.welmedTextPrimary),
                                  decoration: InputDecoration(
                                    hintText: 'Asha Patel',
                                    hintStyle:
                                        TextStyle(color: context.welmedTextMuted),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  const Text(
                                    'SECURITY CODE ',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                      color: WelMedTheme.primaryMaroon,
                                    ),
                                  ),
                                  Text(
                                    '(OPTIONAL)',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                      color: context.welmedTextMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'If your doctor gave you a security code, enter it here. You can also add it later from Settings.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.welmedTextSecondary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_codeVerified && _fetchedDoctor != null)
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFF81C784)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.check_circle,
                                          color: Color(0xFF388E3C)),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Code Verified',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF2E7D32),
                                              ),
                                            ),
                                            Text(
                                              _fetchedDoctor!.doctorDisplayName,
                                              style: const TextStyle(
                                                color: Color(0xFF388E3C),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.6),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          border: Border.all(
                                              color: WelMedTheme.border
                                                  .withValues(alpha: 0.6)),
                                        ),
                                        child: TextField(
                                          controller: _securityCodeController,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: context.welmedTextPrimary),
                                          decoration: InputDecoration(
                                            hintText: 'Enter code',
                                            hintStyle: TextStyle(
                                                color: context.welmedTextMuted),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            filled: false,
                                            contentPadding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton(
                                      onPressed:
                                          _isVerifying ? null : _verifyCode,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            WelMedTheme.primaryMaroon,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 14),
                                      ),
                                      child: _isVerifying
                                          ? const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Text(
                                              'Verify',
                                              style: TextStyle(
                                                  fontWeight: FontWeight.bold),
                                            ),
                                    ),
                                  ],
                                ),
                              if (_codeError != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _codeError!,
                                  style: const TextStyle(
                                    color: WelMedTheme.statusLate,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Medicines Summary Card
                        GlassPanel(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'Medicines',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: context.welmedTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: WelMedTheme.primaryMaroon,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          '${_addedMedicines.length}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _showAddMedicineSheet(),
                                    icon: const Icon(Icons.add,
                                        size: 16,
                                        color: WelMedTheme.primaryMaroon),
                                    label: const Text(
                                      'Add Medicine',
                                      style: TextStyle(
                                        color: WelMedTheme.primaryMaroon,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (_addedMedicines.isEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 24, horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: context.isDark ? Colors.white.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: WelMedTheme.border
                                            .withValues(alpha: 0.6)),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.medication_outlined,
                                        size: 38,
                                        color: WelMedTheme.primaryMaroon
                                            .withValues(alpha: 0.6),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'No Medications Added Yet',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: context.welmedTextPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Add your prescriptions or supplements to set up dosage reminders and safety checks.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: context.welmedTextSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      ElevatedButton.icon(
                                        onPressed: () =>
                                            _showAddMedicineSheet(),
                                        icon: const Icon(Icons.add, size: 16),
                                        label: const Text(
                                            'Add First Medication'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor:
                                              WelMedTheme.primaryMaroon,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 18, vertical: 10),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ..._addedMedicines
                                    .map((med) => _buildMedicineRow(med)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Contextual Bottom Action Bar
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.only(
                        left: 24, right: 24, top: 16, bottom: 32),
                    decoration: BoxDecoration(
                      color: context.isDark ? Colors.white.withValues(alpha: 0.1) : Colors.white.withValues(alpha: 0.6),
                      boxShadow: [
                        BoxShadow(
                          color:
                              WelMedTheme.primaryMaroon.withValues(alpha: 0.05),
                          blurRadius: 20,
                          offset: const Offset(0, -10),
                        )
                      ],
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(32)),
                    ),
                    child: Row(
                      children: [
                        Row(
                          children: [
                            _buildActionCircle(
                                Icons.add,
                                WelMedTheme.primaryMaroon,
                                _showAddMedicineSheet),
                            const SizedBox(width: 12),
                            _buildActionCircle(Icons.remove,
                                context.welmedTextSecondary, _removeLastMedicine),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _onNextPressed,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 18),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(32)),
                              elevation: 8,
                              shadowColor: WelMedTheme.primaryMaroon
                                  .withValues(alpha: 0.4),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'NEXT',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5),
                                ),
                                SizedBox(width: 8),
                                Icon(Icons.arrow_forward, size: 20),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  }


  Widget _buildFieldLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
        color: WelMedTheme.primaryMaroon,
      ),
    );
  }

  Widget _buildActionCircle(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: color),
      ),
    );
  }

  Widget _buildMedicineRow(Medicine med) {
    final timesFormatted = med.scheduleTimes.isNotEmpty
        ? med.scheduleTimes
            .map((t) => TimeUtils.formatTimeString(t))
            .join(', ')
        : 'No times set';
    final windowMinutes =
        EffectTimingEngine.getOnTimeWindowMinutes(med.category);
    final onTimeWindowStr =
        windowMinutes != null ? '±${windowMinutes}m' : 'PRN (Anytime)';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: WelMedTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: WelMedTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: WelMedTheme.border.withValues(alpha: 0.8)),
                ),
                child: Center(
                  child: MedicineVisualWidget(type: med.formVisual, size: 34),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            med.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: context.welmedTextPrimary,
                            ),
                          ),
                        ),
                        if (med.doseAmount.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: WelMedTheme.primaryMaroon
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              med.fullDose,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: WelMedTheme.primaryMaroon,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          med.formVisual.displayName,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: context.welmedTextSecondary,
                          ),
                        ),
                        Text(
                          '•',
                          style: TextStyle(
                              fontSize: 11, color: context.welmedTextMuted),
                        ),
                        Text(
                          med.category.displayName,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: WelMedTheme.tertiaryTeal,
                          ),
                        ),
                        Text(
                          '•',
                          style: TextStyle(
                              fontSize: 11, color: context.welmedTextMuted),
                        ),
                        Text(
                          'Window: $onTimeWindowStr',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: context.welmedTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(Icons.edit_outlined,
                        size: 18, color: context.welmedTextMuted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    splashRadius: 18,
                    onPressed: () => _showAddMedicineSheet(editMed: med),
                    tooltip: 'Edit medicine',
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: WelMedTheme.statusLate),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    splashRadius: 18,
                    onPressed: () {
                      setState(() {
                        _addedMedicines.removeWhere((m) => m.id == med.id);
                      });
                    },
                    tooltip: 'Delete medicine',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(
              height: 1, thickness: 0.8, color: WelMedTheme.border),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              // Times chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: WelMedTheme.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule,
                        size: 12, color: WelMedTheme.primaryMaroon),
                    const SizedBox(width: 4),
                    Text(
                      timesFormatted,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.welmedTextPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              // Duration chip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: WelMedTheme.tertiaryTeal.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.calendar_today,
                        size: 11, color: WelMedTheme.tertiaryTeal),
                    const SizedBox(width: 4),
                    Text(
                      '${med.durationDays} Days',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: WelMedTheme.tertiaryTeal,
                      ),
                    ),
                  ],
                ),
              ),
              // Instructions chip
              if (med.specialInstructions.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: WelMedTheme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.info_outline,
                          size: 12, color: context.welmedTextMuted),
                      const SizedBox(width: 4),
                      Text(
                        med.specialInstructions,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.welmedTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddMedicineSheet extends StatefulWidget {
  final Medicine? initialMedicine;
  final Function(Medicine) onSave;
  const _AddMedicineSheet({this.initialMedicine, required this.onSave});

  @override
  State<_AddMedicineSheet> createState() => _AddMedicineSheetState();
}

class _AddMedicineSheetState extends State<_AddMedicineSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _medNameController;
  late TextEditingController _doseAmountController;
  late TextEditingController _durationController;
  late TextEditingController _instructionsController;
  late TextEditingController _clinicalExplanationController;
  late String _doseUnit;
  late FormFactorType _selectedForm;
  late MedicineCategory _selectedCategory;
  late List<TimeOfDay> _scheduleTimes;
  late String _uuid;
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
    final med = widget.initialMedicine;
    _medNameController = TextEditingController(text: med?.name ?? '');
    _doseAmountController = TextEditingController(text: med?.doseAmount ?? '');
    _doseUnit = med?.doseUnit ?? 'mg';
    _durationController =
        TextEditingController(text: med?.durationDays.toString() ?? '14');
    _instructionsController =
        TextEditingController(text: med?.specialInstructions ?? 'After meals');
    _clinicalExplanationController = TextEditingController(
        text: med?.clinicalExplanation ?? 'Therapeutic course');
    _selectedForm = med?.formVisual ?? FormFactorType.capsule;
    _selectedCategory = med?.category ?? MedicineCategory.other;

    if (med != null && med.scheduleTimes.isNotEmpty) {
      _scheduleTimes = med.scheduleTimes.map((t) {
        final parts = t.split(':');
        return TimeOfDay(
            hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }).toList();
    } else {
      _scheduleTimes = [];
    }
    _uuid = med?.id ?? const Uuid().v4();

    _medNameController.addListener(_onNameChanged);
  }

  void _onNameChanged() {
    final suggested =
        EffectTimingEngine.suggestCategory(_medNameController.text);
    if (suggested != MedicineCategory.other &&
        _selectedCategory == MedicineCategory.other) {
      setState(() {
        _selectedCategory = suggested;
      });
    }
  }

  @override
  void dispose() {
    _medNameController.removeListener(_onNameChanged);
    _medNameController.dispose();
    _doseAmountController.dispose();
    _durationController.dispose();
    _instructionsController.dispose();
    _clinicalExplanationController.dispose();
    super.dispose();
  }

  void _submit() {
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
      id: _uuid,
      name: _medNameController.text.trim(),
      doseAmount: _doseAmountController.text.trim(),
      doseUnit: _doseUnit,
      formVisual: _selectedForm,
      scheduleTimes: _scheduleTimes
          .map((t) =>
              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}')
          .toList(),
      durationDays: int.tryParse(_durationController.text.trim()) ?? 14,
      specialInstructions: _instructionsController.text.trim(),
      startDate: widget.initialMedicine?.startDate ?? DateTime.now(),
      clinicalExplanation: _clinicalExplanationController.text.trim(),
      category: _selectedCategory,
    );

    widget.onSave(med);
    Navigator.of(context).pop();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _scheduleTimes.isNotEmpty
          ? _scheduleTimes.last
          : TimeOfDay.now(),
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

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialMedicine != null;
    final windowMinutes =
        EffectTimingEngine.getOnTimeWindowMinutes(_selectedCategory);
    final onTimeWindowStr =
        windowMinutes != null ? '±${windowMinutes}m' : 'PRN (Anytime)';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFBFBE2), // Cream Background
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
              color: Colors.black26, blurRadius: 28, offset: Offset(0, -8))
        ],
      ),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top drag pill
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: WelMedTheme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Title bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEditing ? 'Edit Medicine' : 'Add Medicine',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: context.welmedTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Configure intake times, dosage, and safety form.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.welmedTextSecondary,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon:
                          Icon(Icons.close, color: context.welmedTextMuted),
                      splashRadius: 20,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 1. Refined Visual Form Factor Picker
                VisualFormFactorPicker(
                  selectedForm: _selectedForm,
                  onFormSelected: (form) =>
                      setState(() => _selectedForm = form),
                ),
                const SizedBox(height: 18),

                // 2. Medicine Name
                const Text('Medicine Name',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _medNameController,
                  textInputAction: TextInputAction.next,
                  validator: (val) => val == null || val.trim().isEmpty
                      ? 'Please enter medicine name'
                      : null,
                  decoration: InputDecoration(
                    hintText: 'e.g. Amoxicillin, Metformin, Lisinopril',
                    filled: true,
                    fillColor: WelMedTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WelMedTheme.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Category with On-time window badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Category',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                      'On-time window: $onTimeWindowStr',
                      style: const TextStyle(
                        fontSize: 11,
                        color: WelMedTheme.primaryMaroon,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<MedicineCategory>(
                  initialValue: _selectedCategory,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: WelMedTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WelMedTheme.border),
                    ),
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

                // 4. Dose Amount & Unit
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Dose Amount',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600)),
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
                              hintText: '250mg/5ml or 500',
                              hintStyle: TextStyle(
                                  color: Colors.black.withValues(alpha: 0.3)),
                              filled: true,
                              fillColor: WelMedTheme.surface,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: WelMedTheme.border),
                              ),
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
                          const Text('Unit',
                              style: TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _doseUnit,
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: WelMedTheme.surface,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: WelMedTheme.border),
                              ),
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

                // 5. Course Duration (Days)
                const Text('Course Duration (Days)',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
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
                    helperMaxLines: 2,
                    filled: true,
                    fillColor: WelMedTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WelMedTheme.border),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 6. Daily Schedule Times
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Daily Schedule Times',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    Container(
                      padding: _highlightAddTimes
                          ? const EdgeInsets.symmetric(horizontal: 4)
                          : null,
                      decoration: _highlightAddTimes
                          ? BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red))
                          : null,
                      child: TextButton.icon(
                        onPressed: _pickTime,
                        icon: Icon(Icons.add,
                            size: 16,
                            color: _highlightAddTimes
                                ? Colors.red
                                : WelMedTheme.primaryMaroon),
                        label: Text('Add Time',
                            style: TextStyle(
                                color: _highlightAddTimes
                                    ? Colors.red
                                    : WelMedTheme.primaryMaroon,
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
                            backgroundColor: Colors.white.withValues(alpha: 0.5),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                                side: BorderSide(
                                    color: Colors.grey.withValues(alpha: 0.3))),
                            label: Text('8:00 AM',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.withValues(alpha: 0.5))),
                            avatar: Icon(Icons.access_time,
                                size: 14,
                                color: Colors.grey.withValues(alpha: 0.5)),
                          )
                        ]
                      : _scheduleTimes.map((t) {
                          return Chip(
                            label: Text(TimeUtils.formatTimeOfDay(t),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            backgroundColor: WelMedTheme.surfaceSubtle,
                            deleteIcon: const Icon(Icons.cancel, size: 16),
                            onDeleted: () =>
                                setState(() => _scheduleTimes.remove(t)),
                          );
                        }).toList(),
                ),
                const SizedBox(height: 16),

                // 7. Special Instructions
                const Text('Special Instructions',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _instructionsController,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    hintText:
                        'e.g. With food / after meals / avoid alcohol / bedtime only',
                    filled: true,
                    fillColor: WelMedTheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: WelMedTheme.border),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WelMedTheme.primaryMaroon,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isEditing ? 'UPDATE MEDICINE' : 'SAVE MEDICINE',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
