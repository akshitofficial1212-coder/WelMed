import 'package:flutter/material.dart';

enum MedicineCategory {
  painFever,
  infectionAntibiotic,
  bloodPressure,
  diabetes,
  thyroid,
  cholesterol,
  stomachAcid,
  breathingReliever,
  breathingPreventer,
  moodAnxiety,
  allergy,
  vitaminSupplement,
  other,
}

extension MedicineCategoryExt on MedicineCategory {
  String get displayName {
    switch (this) {
      case MedicineCategory.painFever:
        return 'Pain / Fever relief';
      case MedicineCategory.infectionAntibiotic:
        return 'Infection / Antibiotic';
      case MedicineCategory.bloodPressure:
        return 'Blood Pressure';
      case MedicineCategory.diabetes:
        return 'Diabetes';
      case MedicineCategory.thyroid:
        return 'Thyroid';
      case MedicineCategory.cholesterol:
        return 'Cholesterol';
      case MedicineCategory.stomachAcid:
        return 'Stomach / Acid';
      case MedicineCategory.breathingReliever:
        return 'Breathing (Reliever)';
      case MedicineCategory.breathingPreventer:
        return 'Breathing (Preventer)';
      case MedicineCategory.moodAnxiety:
        return 'Mood / Anxiety';
      case MedicineCategory.allergy:
        return 'Allergy';
      case MedicineCategory.vitaminSupplement:
        return 'Vitamin / Supplement';
      case MedicineCategory.other:
        return 'Other';
    }
  }
}

enum FormFactorType {
  tabletRegular,
  tabletOval,
  capsule,
  cream,
  syrupSuspension,
  drops,
  lozenge,
  ointmentGel,
  inhalerAerosol,
  injectionInfusion,
  suppositoryPessary,
  patchImplant,
  powder,
  elixir,
  paste,
}

enum FormFactorCategory {
  all,
  oralSolid,
  liquid,
  topical,
  specialized,
}

extension FormFactorCategoryExt on FormFactorCategory {
  String get label {
    switch (this) {
      case FormFactorCategory.all: return 'All Forms';
      case FormFactorCategory.oralSolid: return 'Oral Solid';
      case FormFactorCategory.liquid: return 'Liquid & Drops';
      case FormFactorCategory.topical: return 'Topical & Skin';
      case FormFactorCategory.specialized: return 'Respiratory & Injected';
    }
  }
}

extension FormFactorExtension on FormFactorType {
  String get displayName {
    switch (this) {
      case FormFactorType.tabletRegular: return 'Tablet (Circular)';
      case FormFactorType.tabletOval: return 'Tablet (Oval)';
      case FormFactorType.capsule: return 'Capsule';
      case FormFactorType.cream: return 'Cream';
      case FormFactorType.syrupSuspension: return 'Syrup / Suspension';
      case FormFactorType.drops: return 'Drops';
      case FormFactorType.lozenge: return 'Lozenge';
      case FormFactorType.ointmentGel: return 'Ointment / Gel';
      case FormFactorType.inhalerAerosol: return 'Inhaler / Aerosol';
      case FormFactorType.injectionInfusion: return 'Injection / Infusion';
      case FormFactorType.suppositoryPessary: return 'Suppository / Pessary';
      case FormFactorType.patchImplant: return 'Patch / Implant';
      case FormFactorType.powder: return 'Powder';
      case FormFactorType.elixir: return 'Elixir';
      case FormFactorType.paste: return 'Paste';
    }
  }

  FormFactorCategory get category {
    switch (this) {
      case FormFactorType.tabletRegular:
      case FormFactorType.tabletOval:
      case FormFactorType.capsule:
      case FormFactorType.lozenge:
      case FormFactorType.powder:
        return FormFactorCategory.oralSolid;
      case FormFactorType.syrupSuspension:
      case FormFactorType.drops:
      case FormFactorType.elixir:
        return FormFactorCategory.liquid;
      case FormFactorType.cream:
      case FormFactorType.ointmentGel:
      case FormFactorType.paste:
      case FormFactorType.patchImplant:
        return FormFactorCategory.topical;
      case FormFactorType.inhalerAerosol:
      case FormFactorType.injectionInfusion:
      case FormFactorType.suppositoryPessary:
        return FormFactorCategory.specialized;
    }
  }

  String get routeName {
    switch (this) {
      case FormFactorType.tabletRegular:
      case FormFactorType.tabletOval:
      case FormFactorType.capsule:
      case FormFactorType.powder:
        return 'Oral Route';
      case FormFactorType.lozenge:
        return 'Oral / Sublingual Route';
      case FormFactorType.syrupSuspension:
      case FormFactorType.elixir:
        return 'Oral Liquid Route';
      case FormFactorType.drops:
        return 'Ophthalmic / Otic / Oral Drops';
      case FormFactorType.cream:
      case FormFactorType.ointmentGel:
      case FormFactorType.paste:
        return 'Topical Dermatological Route';
      case FormFactorType.patchImplant:
        return 'Transdermal Absorption';
      case FormFactorType.inhalerAerosol:
        return 'Inhalation Pulmonary Route';
      case FormFactorType.injectionInfusion:
        return 'Subcutaneous / Intramuscular Route';
      case FormFactorType.suppositoryPessary:
        return 'Rectal / Vaginal Route';
    }
  }

  String get administrationGuidance {
    switch (this) {
      case FormFactorType.tabletRegular:
        return 'Take with a full glass of water (200ml). Swallow whole unless scored by manufacturer for splitting.';
      case FormFactorType.tabletOval:
        return 'Elongated caplet for easier passage. Drink water before and after swallowing to prevent esophageal adhesion.';
      case FormFactorType.capsule:
        return 'Swallow whole with cold water. Never crush, chew, or open prolonged-release beads unless approved by doctor.';
      case FormFactorType.cream:
        return 'Apply a thin, even layer to clean, dry skin. Gently massage until fully absorbed into the dermis.';
      case FormFactorType.ointmentGel:
        return 'Creates a soothing protective barrier. Smooth gently over the targeted site without friction or aggressive rubbing.';
      case FormFactorType.paste:
        return 'Thick localized adhesion. Apply directly onto the designated irritation or barrier area with clean fingertips.';
      case FormFactorType.syrupSuspension:
        return 'Shake bottle thoroughly for 10 seconds before measuring. Always use the calibrated syringe or dosing spoon.';
      case FormFactorType.elixir:
        return 'Clear oral liquid solution. Measure the exact volume carefully with medical measuring apparatus.';
      case FormFactorType.drops:
        return 'Tilt head back, invert dropper smoothly. Do not touch dropper tip to eye, ear canal, or skin to prevent contamination.';
      case FormFactorType.lozenge:
        return 'Allow to dissolve slowly in the mouth without chewing or crunching for optimal localized therapeutic release.';
      case FormFactorType.inhalerAerosol:
        return 'Shake well 5s. Exhale completely, seal lips around mouthpiece, press canister during slow deep inhalation, and hold breath 10s.';
      case FormFactorType.injectionInfusion:
        return 'Clean skin with alcohol swab and let dry. Pinch skin gently, inject at designated angle, and dispose safely in a sharps box.';
      case FormFactorType.suppositoryPessary:
        return 'Moisten tip with cold water if needed for lubrication. Insert gently and remain resting horizontally for 15 minutes.';
      case FormFactorType.patchImplant:
        return 'Apply to clean, dry, hairless skin. Press firmly with palm for 30s. Rotate application sites each time.';
      case FormFactorType.powder:
        return 'Dissolve or disperse thoroughly in the recommended liquid volume immediately before intake. Do not inhale dry powder.';
    }
  }

  String get commonExamples {
    switch (this) {
      case FormFactorType.tabletRegular: return 'Aspirin, Metformin, Lisinopril, Paracetamol';
      case FormFactorType.tabletOval: return 'Amoxicillin, Ibuprofen 600mg, Ciprofloxacin';
      case FormFactorType.capsule: return 'Omeprazole, Doxycycline, Gabapentin, Fluoxetine';
      case FormFactorType.cream: return 'Hydrocortisone, Clotrimazole, Betamethasone';
      case FormFactorType.ointmentGel: return 'Diclofenac gel, Petroleum barrier, Neomycin';
      case FormFactorType.paste: return 'Zinc oxide paste, Triamcinolone dental paste';
      case FormFactorType.syrupSuspension: return 'Cough syrup, Amoxicillin liquid, Antacid suspension';
      case FormFactorType.elixir: return 'Dexamethasone elixir, Digoxin pediatric elixir';
      case FormFactorType.drops: return 'Eye lubricant drops, Ear antibiotic, Vitamin D3';
      case FormFactorType.lozenge: return 'Chloraseptic, Strepsils, Nicotine lozenge';
      case FormFactorType.inhalerAerosol: return 'Albuterol / Salbutamol, Budesonide, Fluticasone';
      case FormFactorType.injectionInfusion: return 'Insulin glargine, Epinephrine auto-injector, Heparin';
      case FormFactorType.suppositoryPessary: return 'Glycerin suppository, Paracetamol suppository';
      case FormFactorType.patchImplant: return 'Nicotine patch, Fentanyl patch, Estradiol patch';
      case FormFactorType.powder: return 'Oral rehydration salts, Polyethylene glycol 3350';
    }
  }

  IconData get defaultIcon {
    switch (this) {
      case FormFactorType.cream:
      case FormFactorType.ointmentGel:
      case FormFactorType.paste:
        return Icons.sanitizer;
      case FormFactorType.syrupSuspension:
      case FormFactorType.elixir:
        return Icons.medication_liquid;
      case FormFactorType.drops:
        return Icons.opacity;
      case FormFactorType.inhalerAerosol:
        return Icons.air;
      case FormFactorType.injectionInfusion:
        return Icons.vaccines;
      case FormFactorType.patchImplant:
        return Icons.healing;
      case FormFactorType.powder:
        return Icons.blur_on;
      default:
        return Icons.medication;
    }
  }
}

enum DoseStatus {
  taken,
  late,
  skipped,
  missed,
  upcoming,
  unscheduled,
}

enum QuestionType {
  quickQuestion,
  symptomNote,
  concernFlag,
  observation,
  lifestyleNote,
}

extension QuestionTypeExt on QuestionType {
  String get label {
    switch (this) {
      case QuestionType.quickQuestion:
        return 'Quick Question';
      case QuestionType.symptomNote:
        return 'Symptom Note';
      case QuestionType.concernFlag:
        return 'Concern Flag';
      case QuestionType.observation:
        return 'Observation';
      case QuestionType.lifestyleNote:
        return 'Lifestyle Note';
    }
  }

  Color get color {
    switch (this) {
      case QuestionType.quickQuestion:
        return Colors.blue.shade700;
      case QuestionType.symptomNote:
        return Colors.amber.shade800;
      case QuestionType.concernFlag:
        return Colors.red.shade700;
      case QuestionType.observation:
        return Colors.teal.shade700;
      case QuestionType.lifestyleNote:
        return Colors.purple.shade700;
    }
  }
}

class Medicine {
  final String id;
  final String name;
  final String doseAmount; // e.g., "500", "10", "2"
  final String doseUnit; // e.g., "mg", "ml", "puffs", "drops"
  final FormFactorType formVisual;
  final List<String> scheduleTimes; // e.g., ["08:00", "20:00"]
  final int durationDays;
  final String specialInstructions; // e.g., "With food", "Bedtime only"
  final bool isArchived;
  final DateTime startDate;
  final String clinicalExplanation;
  final MedicineCategory category;
  final bool refillAlertSent;

  Medicine({
    required this.id,
    required this.name,
    required this.doseAmount,
    required this.doseUnit,
    required this.formVisual,
    required this.scheduleTimes,
    required this.durationDays,
    required this.specialInstructions,
    this.isArchived = false,
    required this.startDate,
    this.clinicalExplanation = 'Maintains steady therapeutic levels.',
    this.category = MedicineCategory.other,
    this.refillAlertSent = false,
  });

  String get fullDose => '$doseAmount $doseUnit';

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'doseAmount': doseAmount,
        'doseUnit': doseUnit,
        'formVisual': formVisual.name,
        'scheduleTimes': scheduleTimes,
        'durationDays': durationDays,
        'specialInstructions': specialInstructions,
        'isArchived': isArchived,
        'startDate': startDate.toIso8601String(),
        'clinicalExplanation': clinicalExplanation,
        'category': category.name,
        'refillAlertSent': refillAlertSent,
      };

  factory Medicine.fromJson(Map<String, dynamic> json) => Medicine(
        id: json['id'],
        name: json['name'],
        doseAmount: json['doseAmount'],
        doseUnit: json['doseUnit'],
        formVisual: FormFactorType.values.firstWhere(
          (e) => e.name == json['formVisual'],
          orElse: () => FormFactorType.tabletRegular,
        ),
        scheduleTimes: List<String>.from(json['scheduleTimes']),
        durationDays: json['durationDays'],
        specialInstructions: json['specialInstructions'],
        isArchived: json['isArchived'] ?? false,
        startDate: DateTime.parse(json['startDate']),
        clinicalExplanation: json['clinicalExplanation'] ?? '',
        category: MedicineCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => MedicineCategory.other,
        ),
        refillAlertSent: json['refillAlertSent'] ?? false,
      );

  Medicine copyWith({
    String? id,
    String? name,
    String? doseAmount,
    String? doseUnit,
    FormFactorType? formVisual,
    List<String>? scheduleTimes,
    int? durationDays,
    String? specialInstructions,
    bool? isArchived,
    DateTime? startDate,
    String? clinicalExplanation,
    MedicineCategory? category,
    bool? refillAlertSent,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      doseAmount: doseAmount ?? this.doseAmount,
      doseUnit: doseUnit ?? this.doseUnit,
      formVisual: formVisual ?? this.formVisual,
      scheduleTimes: scheduleTimes ?? this.scheduleTimes,
      durationDays: durationDays ?? this.durationDays,
      specialInstructions: specialInstructions ?? this.specialInstructions,
      isArchived: isArchived ?? this.isArchived,
      startDate: startDate ?? this.startDate,
      clinicalExplanation: clinicalExplanation ?? this.clinicalExplanation,
      category: category ?? this.category,
      refillAlertSent: refillAlertSent ?? this.refillAlertSent,
    );
  }
}

class DoseRecord {
  final String id;
  final String medicineId;
  final DateTime scheduledTime;
  final DateTime recordedTime;
  final DoseStatus status;
  final String clinicalNotes;
  final int? feelingScore; // Discrete 1 to 5: 1=Poor/Side-effect, 5=Great
  final bool isUnscheduled;

  DoseRecord({
    required this.id,
    required this.medicineId,
    required this.scheduledTime,
    required this.recordedTime,
    required this.status,
    this.clinicalNotes = '',
    this.feelingScore,
    this.isUnscheduled = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'medicineId': medicineId,
        'scheduledTime': scheduledTime.toIso8601String(),
        'recordedTime': recordedTime.toIso8601String(),
        'status': status.name,
        'clinicalNotes': clinicalNotes,
        'feelingScore': feelingScore,
        'isUnscheduled': isUnscheduled,
      };

  factory DoseRecord.fromJson(Map<String, dynamic> json) => DoseRecord(
        id: json['id'],
        medicineId: json['medicineId'],
        scheduledTime: DateTime.parse(json['scheduledTime']),
        recordedTime: DateTime.parse(json['recordedTime']),
        status: DoseStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => DoseStatus.taken,
        ),
        clinicalNotes: json['clinicalNotes'] ?? '',
        feelingScore: json['feelingScore'],
        isUnscheduled: json['isUnscheduled'] ?? false,
      );
}

class QuestionEntry {
  final String id;
  final QuestionType type;
  final String? medicineId;
  final String text;
  final DateTime timestamp;
  final bool isAddressed;

  QuestionEntry({
    required this.id,
    required this.type,
    this.medicineId,
    required this.text,
    required this.timestamp,
    this.isAddressed = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'medicineId': medicineId,
        'text': text,
        'timestamp': timestamp.toIso8601String(),
        'isAddressed': isAddressed,
      };

  factory QuestionEntry.fromJson(Map<String, dynamic> json) => QuestionEntry(
        id: json['id'],
        type: QuestionType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => QuestionType.quickQuestion,
        ),
        medicineId: json['medicineId'],
        text: json['text'],
        timestamp: DateTime.parse(json['timestamp']),
        isAddressed: json['isAddressed'] ?? false,
      );
}

class PatientProfile {
  final String uuid;
  final String name;
  final String doctorName;
  final String doctorCode;
  final String medicalAdvice;
  final String googleReviewUrl;
  final String clinicName;
  final bool hasFetchedFromServer;

  PatientProfile({
    required this.uuid,
    required this.name,
    required this.doctorName,
    required this.doctorCode,
    required this.medicalAdvice,
    this.googleReviewUrl = '',
    this.clinicName = '',
    this.hasFetchedFromServer = false,
  });

  Map<String, dynamic> toJson() => {
        'uuid': uuid,
        'name': name,
        'doctorName': doctorName,
        'doctorCode': doctorCode,
        'medicalAdvice': medicalAdvice,
        'googleReviewUrl': googleReviewUrl,
        'clinicName': clinicName,
        'hasFetchedFromServer': hasFetchedFromServer,
      };

  factory PatientProfile.fromJson(Map<String, dynamic> json) => PatientProfile(
        uuid: json['uuid'] ?? '',
        name: json['name'] ?? '',
        doctorName: json['doctorName'] ?? '',
        doctorCode: json['doctorCode'] ?? '',
        medicalAdvice: json['medicalAdvice'] ?? '',
        googleReviewUrl: json['googleReviewUrl'] ?? '',
        clinicName: json['clinicName'] ?? '',
        hasFetchedFromServer: json['hasFetchedFromServer'] ?? false,
      );

  PatientProfile copyWith({
    String? uuid,
    String? name,
    String? doctorName,
    String? doctorCode,
    String? medicalAdvice,
    String? googleReviewUrl,
    String? clinicName,
    bool? hasFetchedFromServer,
  }) {
    return PatientProfile(
      uuid: uuid ?? this.uuid,
      name: name ?? this.name,
      doctorName: doctorName ?? this.doctorName,
      doctorCode: doctorCode ?? this.doctorCode,
      medicalAdvice: medicalAdvice ?? this.medicalAdvice,
      googleReviewUrl: googleReviewUrl ?? this.googleReviewUrl,
      clinicName: clinicName ?? this.clinicName,
      hasFetchedFromServer: hasFetchedFromServer ?? this.hasFetchedFromServer,
    );
  }
}
