import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import 'medicine_visual_widget.dart';

class VisualFormFactorPicker extends StatefulWidget {
  final FormFactorType selectedForm;
  final ValueChanged<FormFactorType> onFormSelected;
  final bool showHeader;

  const VisualFormFactorPicker({
    super.key,
    required this.selectedForm,
    required this.onFormSelected,
    this.showHeader = true,
  });

  /// Opens the Comprehensive Visual Medication Guide modal bottom sheet
  static Future<FormFactorType?> showVisualGuideModal(
    BuildContext context, {
    FormFactorType? initial,
    ValueChanged<FormFactorType>? onSelect,
  }) {
    return showModalBottomSheet<FormFactorType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ComprehensiveVisualGuideSheet(
        initial: initial,
        onSelect: onSelect,
      ),
    );
  }

  @override
  State<VisualFormFactorPicker> createState() => _VisualFormFactorPickerState();
}

class _VisualFormFactorPickerState extends State<VisualFormFactorPicker> {
  FormFactorCategory _selectedCategory = FormFactorCategory.all;

  List<FormFactorType> get _filteredForms {
    if (_selectedCategory == FormFactorCategory.all) {
      return FormFactorType.values;
    }
    return FormFactorType.values
        .where((f) => f.category == _selectedCategory)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? WelMedTheme.darkTextPrimary : WelMedTheme.textPrimary;
    final textSecondary =
        isDark ? WelMedTheme.darkTextSecondary : WelMedTheme.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHeader) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VISUAL FORM FACTOR',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: context.welmedPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Match your medication with its physical shape for safety.',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.welmedTextSecondary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => VisualFormFactorPicker.showVisualGuideModal(
                  context,
                  initial: widget.selectedForm,
                  onSelect: widget.onFormSelected,
                ),
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: const Text(
                  'Visual Guide',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: context.welmedPrimary,
                  backgroundColor:
                      context.welmedPrimary.withValues(alpha: 0.08),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: FormFactorCategory.values.map((cat) {
              final isCatSelected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(cat.label),
                  selected: isCatSelected,
                  onSelected: (selected) {
                    if (selected) {
                      setState(() => _selectedCategory = cat);
                    }
                  },
                  selectedColor: context.welmedPrimary,
                  labelStyle: TextStyle(
                    color: isCatSelected ? Colors.white : textSecondary,
                    fontSize: 11.5,
                    fontWeight:
                        isCatSelected ? FontWeight.bold : FontWeight.w600,
                  ),
                  backgroundColor:
                      isDark ? Colors.white10 : Colors.white.withValues(alpha: 0.65),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isCatSelected
                          ? WelMedTheme.primaryMaroon
                          : WelMedTheme.border.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),

        // Carousel of Form Factors
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: isDark
                ? WelMedTheme.darkSurface.withValues(alpha: 0.75)
                : WelMedTheme.surface.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: isDark ? Colors.white12 : WelMedTheme.border),
          ),
          child: SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: _filteredForms.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final form = _filteredForms[index];
                final isSelected = widget.selectedForm == form;

                return GestureDetector(
                  onTap: () => widget.onFormSelected(form),
                  child: Semantics(
                    label: 'Medicine form: ${form.displayName}',
                    selected: isSelected,
                    button: true,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      width: 94,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? context.welmedPrimary.withValues(alpha: 0.08)
                            : (isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.white.withValues(alpha: 0.90)),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? WelMedTheme.primaryMaroon
                              : (isDark
                                  ? Colors.white24
                                  : WelMedTheme.border
                                      .withValues(alpha: 0.8)),
                          width: isSelected ? 2.0 : 1.0,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: WelMedTheme.primaryMaroon
                                      .withValues(alpha: 0.16),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.02),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                MedicineVisualWidget(type: form, size: 42),
                                const SizedBox(height: 6),
                                Text(
                                  form.displayName,
                                  maxLines: 2,
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    height: 1.15,
                                    letterSpacing: -0.2,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? WelMedTheme.primaryMaroon
                                        : textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Positioned(
                              top: -2,
                              right: -2,
                              child: Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  color: context.welmedPrimary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Selected Form Guidance Card (Comprehensive Visual Guide Detail)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: WelMedTheme.terracotta.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: WelMedTheme.terracotta.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: WelMedTheme.terracotta.withValues(alpha: 0.2),
                  ),
                ),
                child: MedicineVisualWidget(
                  type: widget.selectedForm,
                  size: 44,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.selectedForm.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: context.welmedTextPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: WelMedTheme.primaryMaroon
                                .withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.selectedForm.routeName.toUpperCase(),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: context.welmedPrimary,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.selectedForm.administrationGuidance,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.welmedTextSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Common: ${widget.selectedForm.commonExamples}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontStyle: FontStyle.italic,
                        color: context.welmedTextSecondary.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Comprehensive Visual Medication Guide Modal Bottom Sheet
class _ComprehensiveVisualGuideSheet extends StatefulWidget {
  final FormFactorType? initial;
  final ValueChanged<FormFactorType>? onSelect;

  const _ComprehensiveVisualGuideSheet({
    this.initial,
    this.onSelect,
  });

  @override
  State<_ComprehensiveVisualGuideSheet> createState() =>
      _ComprehensiveVisualGuideSheetState();
}

class _ComprehensiveVisualGuideSheetState
    extends State<_ComprehensiveVisualGuideSheet> {
  FormFactorCategory _category = FormFactorCategory.all;
  String _search = '';

  List<FormFactorType> get _filteredList {
    return FormFactorType.values.where((f) {
      if (_category != FormFactorCategory.all && f.category != _category) {
        return false;
      }
      if (_search.isNotEmpty) {
        final q = _search.toLowerCase();
        final matchName = f.displayName.toLowerCase().contains(q);
        final matchGuide = f.administrationGuidance.toLowerCase().contains(q);
        final matchEx = f.commonExamples.toLowerCase().contains(q);
        return matchName || matchGuide || matchEx;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary =
        isDark ? WelMedTheme.darkTextPrimary : WelMedTheme.textPrimary;
    final textSecondary =
        isDark ? WelMedTheme.darkTextSecondary : WelMedTheme.textSecondary;

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.96,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1B18) : WelMedTheme.background,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Drag Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CLINICAL REFERENCE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: context.welmedPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Visual Medication Guide',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // Search Box
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: TextField(
                  onChanged: (val) => setState(() => _search = val.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search forms, guidance, or drug examples...',
                    hintStyle: TextStyle(
                      fontSize: 13,
                      color: textSecondary.withValues(alpha: 0.7),
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white24 : WelMedTheme.border,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? Colors.white12 : WelMedTheme.border,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Category Tabs
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: FormFactorCategory.values.map((cat) {
                      final isCatSelected = _category == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(cat.label),
                          selected: isCatSelected,
                          onSelected: (selected) {
                            if (selected) setState(() => _category = cat);
                          },
                          selectedColor: context.welmedPrimary,
                          labelStyle: TextStyle(
                            color: isCatSelected ? Colors.white : textSecondary,
                            fontSize: 11.5,
                            fontWeight: isCatSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                          ),
                          backgroundColor: isDark
                              ? Colors.white10
                              : Colors.white.withValues(alpha: 0.65),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isCatSelected
                                  ? WelMedTheme.primaryMaroon
                                  : WelMedTheme.border
                                      .withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // List of Forms with Rich Guidance
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: _filteredList.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final form = _filteredList[index];
                    final isCurrent = widget.initial == form;

                    return Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isCurrent
                              ? WelMedTheme.primaryMaroon
                              : (isDark
                                  ? Colors.white12
                                  : WelMedTheme.border),
                          width: isCurrent ? 2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: InkWell(
                        onTap: () {
                          widget.onSelect?.call(form);
                          Navigator.pop(context, form);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white10
                                      : WelMedTheme.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: MedicineVisualWidget(
                                  type: form,
                                  size: 48,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            form.displayName,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: isCurrent
                                                  ? WelMedTheme.primaryMaroon
                                                  : textPrimary,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: WelMedTheme.primaryMaroon
                                                .withValues(alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            form.routeName.toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: context.welmedPrimary,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      form.administrationGuidance,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: textSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Examples: ',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: context.welmedTextMuted,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            form.commonExamples,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: textSecondary
                                                  .withValues(alpha: 0.85),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
