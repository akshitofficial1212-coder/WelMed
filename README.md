# WelMed — Patient Clinical Memory & Medication Adherence App

Built strictly in accordance with **WelMed Master Intelligence Document (Segments 3 & 4)**.

---

## 🏛️ Architecture & Philosophy

- **Clinical Memory Over Pill Reminder:** Turns raw compliance data into clinical intelligence.
- **Offline-First:** All features (dose logging, adherence calculations, question capture, PDF generation) run 100% on-device without internet access.
- **Single-Node Model:** The patient owns the data. Artifact outputs connect stakeholders:
  - **Doctor Flow:** Instant clinical PDF dossier readable under 60 seconds.
  - **Family Flow:** Read-only snapshot of current status without login friction.
- **Elderly Safety First:** Physical pill representations via a built-in visual library to eliminate confusion.

---

## 📂 Project Structure

```text
welmed/
├── pubspec.yaml               # Flutter dependencies & metadata
├── README.md                  # System & architectural documentation
└── lib/
    ├── main.dart              # Application entry point
    ├── core/
    │   └── theme.dart         # WelMed design system tokens & typography
    ├── models/
    │   └── models.dart        # Medicine, DoseRecord, QuestionEntry, PatientProfile
    ├── services/
    │   ├── storage_service.dart     # Offline storage, dynamic adherence & mood analytics
    │   ├── pdf_service.dart         # Instant on-device PDF report generator
    │   └── notification_service.dart# OS-level exact alarms & reminders
    ├── widgets/
    │   ├── medicine_visual_widget.dart # Visual library (capsules, tablets, drops, etc.)
    │   ├── adherence_ring.dart         # Circular compliance ring & tier badges
    │   ├── adherence_heatmap.dart      # 90-day GitHub-style adherence grid
    │   ├── weekly_strip.dart           # M T W T F S S day indicator strip
    │   ├── dose_detail_modal.dart      # Focus modal, status toggle, & feeling prompt
    │   ├── ask_doctor_modal.dart       # Capture visit questions & symptoms
    │   └── unscheduled_dose_modal.dart # Off-schedule intake capture
    └── screens/
        ├── main_navigation_screen.dart # Bottom Nav (HOME, SPECIFIC, OVERALL, CHECKLIST) + FAB
        ├── home_screen.dart            # 9A: Daily Overview & insight cards
        ├── specific_screen.dart        # 9B: Per-Medicine deep dive & compliance
        ├── overall_screen.dart         # 9C: Performance gallery & PDF export
        ├── checklist_screen.dart       # 9D: Operational daily command center
        ├── dose_score_detail_screen.dart # 9E: 30-day drill-down & clinical rank
        └── add_medicine_screen.dart    # 7: Visual form factor picker & scheduling
```

---

## 🚀 How to Run & Access

1. **In Visual Studio Code:**
   - Open VS Code.
   - Choose **File > Open Folder...** and select `C:\Users\APP\Documents\Custom Office Templates\welmed`.
2. **From Terminal / Command Prompt:**
   ```bash
   cd "C:\Users\APP\Documents\Custom Office Templates\welmed"
   flutter pub get
   flutter run
   ```
