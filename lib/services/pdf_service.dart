import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/widgets.dart' show TableHelper;
import 'package:printing/printing.dart';
import '../models/models.dart';
import '../services/storage_service.dart';
import '../core/time_utils.dart';

class PdfExportService {
  static Future<Uint8List> generateClinicalReport(StorageService storage) async {
    final pdf = pw.Document();
    final patient = storage.patient;
    final medicines = storage.medicines;
    final questions = storage.questions;
    final snapshot = storage.intelligence;
    final now = DateTime.now();
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');

    final overallAdherence = snapshot.overallCompletionRate;
    final letterGrade = snapshot.consistencyGrade;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header Banner
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('881337'),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'WELMED - CLINICAL SUMMARY REPORT',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Patient Clinical Memory & Adherence Dossier',
                        style: const pw.TextStyle(color: PdfColors.grey200, fontSize: 10),
                      ),
                    ],
                  ),
                  pw.Text(
                    'CONFIDENTIAL MEDICAL RECORD',
                    style: pw.TextStyle(color: PdfColors.white, fontSize: 8, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),

            // Patient Meta Box
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('Patient: ${patient.name}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
                      pw.Text('Doctor: ${patient.doctorName}', style: const pw.TextStyle(fontSize: 10)),
                      pw.Text('Clinic Code: ${patient.doctorCode}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Report Window: Last 90 Days', style: const pw.TextStyle(fontSize: 10)),
                      pw.Text('Generated: ${dateFormat.format(now)}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.Text('Status: Offline Verified', style: pw.TextStyle(fontSize: 10, color: PdfColors.green800, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Section: ACTIVE PRESCRIPTIONS
            _sectionHeader('ACTIVE PRESCRIPTIONS'),
            TableHelper.fromTextArray(
              headers: ['Medicine', 'Dose', 'Schedule', 'Course Duration', 'Status'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('4C0519')),
              cellHeight: 22,
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              data: medicines.map((m) {
                return [
                  m.name,
                  m.fullDose,
                  m.scheduleTimes.map(TimeUtils.formatTimeString).join(', '),
                  '${m.durationDays} Days',
                  m.isArchived ? 'Archived' : 'Active',
                ];
              }).toList(),
            ),
            pw.SizedBox(height: 16),

            // Section: 90-DAY ADHERENCE & CONSISTENCY GRADE
            _sectionHeader('90-DAY ADHERENCE SUMMARY'),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text('Overall Consistency', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                      pw.Text('${overallAdherence.toInt()}%', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('15803D'))),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Consistency Grade', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                      pw.Text(letterGrade, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('881337'))),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Trend (vs Prior Cycle)', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                      pw.Text(snapshot.selfComparisonText, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Section: PER-MEDICINE COMPLIANCE
            _sectionHeader('PER-MEDICINE COMPLIANCE & MOOD IMPACT'),
            TableHelper.fromTextArray(
              headers: ['Medicine', 'Compliance %', 'Current Streak', 'Mood / Feeling Impact'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('334155')),
              cellHeight: 22,
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              data: medicines.map((m) {
                final medIntel = snapshot.medicineAnalytics[m.id];
                final rate = medIntel?.adherenceRate ?? 0.0;
                final streak = medIntel?.currentStreakDays ?? 0;
                final mood = medIntel?.moodImpactLabel ?? 'Stable';
                return [
                  m.name,
                  '${rate.toInt()}%',
                  '$streak Days',
                  mood,
                ];
              }).toList(),
            ),
            pw.SizedBox(height: 16),

            // Section: PATIENT QUESTIONS & OBSERVATIONS FOR THIS VISIT
            _sectionHeader('PATIENT QUESTIONS & OBSERVATIONS FOR THIS VISIT'),
            if (questions.isEmpty)
              pw.Text('No observations logged for this period.', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))
            else
              ...questions.map((q) {
                final med = medicines.where((m) => m.id == q.medicineId).firstOrNull;
                return pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 6),
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '[${q.type.label.toUpperCase()}] ${med != null ? 'Re: ${med.name}' : 'General'}',
                            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('881337')),
                          ),
                          pw.Text(
                            DateFormat('MMM d, h:mm a').format(q.timestamp),
                            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(q.text, style: const pw.TextStyle(fontSize: 9)),
                    ],
                  ),
                );
              }),
            pw.SizedBox(height: 14),

            // Footer note for doctor
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.amber50,
                border: pw.Border.all(color: PdfColors.amber300),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              ),
              child: pw.Text(
                'Clinical Note: Generated from on-device tamper-resistant logs. Designed for rapid interpretation in under 60 seconds.',
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.brown800),
              ),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _sectionHeader(String title) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 10.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColor.fromHex('0F172A'),
        ),
      ),
    );
  }

  static Future<void> exportAndPrint(StorageService storage) async {
    final bytes = await generateClinicalReport(storage);
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => bytes,
      name: 'WelMed_Clinical_Report_${storage.patient.name.replaceAll(' ', '_')}.pdf',
    );
  }
}

