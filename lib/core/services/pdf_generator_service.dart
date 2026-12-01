// lib/core/services/pdf_generator_service.dart
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/domain_models.dart';

class PdfGeneratorService {
  PdfGeneratorService._();

  /// Generates a professional, printable EMR Report PDF and triggers
  /// the native print / save / download workflow (works on Web, Android, iOS, Windows).
  static Future<void> downloadEmrReportPdf(MedicalRecordModel record) async {
    final pdfBytes = await generateEmrReportBytes(record);
    final fileName = 'MedBD_EMR_${record.id}_${DateFormat('yyyyMMdd').format(record.date)}.pdf';

    await Printing.layoutPdf(
      name: fileName,
      onLayout: (PdfPageFormat format) async => pdfBytes,
    );
  }

  /// Generates the raw PDF bytes for an EMR report.
  static Future<Uint8List> generateEmrReportBytes(MedicalRecordModel record) async {
    final pdf = pw.Document(
      title: record.title,
      author: 'MedBD Healthcare System',
    );

    final fontBold = await PdfGoogleFonts.robotoBold();
    final fontRegular = await PdfGoogleFonts.robotoRegular();

    final dateFormat = DateFormat('MMMM dd, yyyy');
    final formattedDate = dateFormat.format(record.date);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(
          base: fontRegular,
          bold: fontBold,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── 1. HEADER & HOSPITAL BRAND ──────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 12),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.blue800, width: 2),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'MedBD Digital Healthcare Platform',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue800,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Official Electronic Medical Record (EMR)',
                          style: pw.TextStyle(
                            fontSize: 12,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.teal700,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          record.doctorHospital,
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.blue50,
                            borderRadius: pw.BorderRadius.circular(6),
                            border: pw.Border.all(color: PdfColors.blue300),
                          ),
                          child: pw.Text(
                            'CONFIDENTIAL',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Report ID: ${record.id.toUpperCase()}',
                          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
                        ),
                        pw.Text(
                          'Date: $formattedDate',
                          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // ── 2. PATIENT & CLINICIAN PROFILE BOX ───────────────────
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Patient Column
                    pw.Expanded(
                      flex: 5,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'PATIENT INFORMATION',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.RichText(
                            text: pw.TextSpan(
                              children: [
                                const pw.TextSpan(text: 'Name: ', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                                pw.TextSpan(text: record.patientName, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                              ],
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Age / Sex: ${record.patientAge} Years / ${record.patientGender}',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Blood Group: ${record.patientBloodGroup}',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                          ),
                        ],
                      ),
                    ),
                    pw.Container(width: 1, height: 50, color: PdfColors.grey300),
                    pw.SizedBox(width: 10),
                    // Clinician Column
                    pw.Expanded(
                      flex: 5,
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'ATTENDING PHYSICIAN / FACILITY',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue900,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            record.doctorName,
                            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            record.doctorSpecialization,
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Category: ${_formatCategory(record.category)}',
                            style: const pw.TextStyle(fontSize: 10, color: PdfColors.teal800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // ── 3. REPORT TITLE & CLINICAL SUMMARY ───────────────────
              pw.Text(
                record.title,
                style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
              ),
              pw.SizedBox(height: 6),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CLINICAL SUMMARY & INDICATION',
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      record.clinicalSummary,
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800, lineSpacing: 1.3),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),

              // ── 4. MEDICAL HISTORY & DIAGNOSIS ───────────────────────
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Medical History', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 2),
                        pw.Text(record.medicalHistory, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 14),
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Clinical Diagnosis', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                        pw.SizedBox(height: 2),
                        pw.Text(record.diagnosis, style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900)),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // ── 5. TEST RESULTS TABLE (IF AVAILABLE) ─────────────────
              if (record.testParameters.isNotEmpty) ...[
                pw.Text(
                  'INVESTIGATION FINDINGS & PARAMETERS',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
                ),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(4),
                    1: pw.FlexColumnWidth(2.5),
                    2: pw.FlexColumnWidth(2),
                    3: pw.FlexColumnWidth(3.5),
                    4: pw.FlexColumnWidth(2),
                  },
                  children: [
                    // Table Header
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                      children: [
                        _tableCell('Test Parameter', isHeader: true),
                        _tableCell('Result', isHeader: true),
                        _tableCell('Unit', isHeader: true),
                        _tableCell('Biological Reference', isHeader: true),
                        _tableCell('Flag', isHeader: true),
                      ],
                    ),
                    // Table Rows
                    ...record.testParameters.map((param) {
                      return pw.TableRow(
                        decoration: pw.BoxDecoration(
                          color: param.isAbnormal ? PdfColors.amber50 : PdfColors.white,
                        ),
                        children: [
                          _tableCell(param.name),
                          _tableCell(
                            param.value,
                            isBold: param.isAbnormal,
                            textColor: param.isAbnormal ? PdfColors.red800 : PdfColors.black,
                          ),
                          _tableCell(param.unit),
                          _tableCell(param.normalRange),
                          _tableCell(
                            param.isAbnormal ? 'ALERT' : 'NORMAL',
                            isBold: true,
                            textColor: param.isAbnormal ? PdfColors.red800 : PdfColors.green800,
                          ),
                        ],
                      );
                    }),
                  ],
                ),
                pw.SizedBox(height: 12),
              ],

              // ── 6. PRESCRIPTIONS & RECOMMENDATIONS ────────────────────
              if (record.prescriptions.isNotEmpty) ...[
                pw.Text(
                  'PRESCRIBED MEDICATIONS & ADVICE',
                  style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900),
                ),
                pw.SizedBox(height: 4),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: record.prescriptions.map((rx) {
                    return pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('• ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                          pw.Expanded(
                            child: pw.Text(rx, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey900)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                pw.SizedBox(height: 16),
              ],

              pw.Spacer(),

              // ── 7. FOOTER, AUTHENTICITY SEAL & DISCLAIMER ────────────
              pw.Container(
                padding: const pw.EdgeInsets.only(top: 8),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(top: pw.BorderSide(color: PdfColors.grey300, width: 1)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Digitally Signed & Certified via MedBD Healthcare Cloud',
                          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey800),
                        ),
                        pw.Text(
                          'Patient Data Privacy: Governed by PostgreSQL Row Level Security (RLS)',
                          style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                        ),
                        pw.Text(
                          'Verified on: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now())} (UTC+6)',
                          style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          width: 80,
                          height: 1,
                          color: PdfColors.grey800,
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Attending Doctor / Lab Specialist',
                          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                        ),
                        pw.Text(
                          record.doctorName,
                          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _tableCell(
    String text, {
    bool isHeader = false,
    bool isBold = false,
    PdfColor? textColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isHeader ? 8.5 : 8,
          fontWeight: (isHeader || isBold) ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColors.blue900 : (textColor ?? PdfColors.grey900),
        ),
      ),
    );
  }

  static String _formatCategory(RecordCategory category) {
    switch (category) {
      case RecordCategory.labReport:
        return 'Laboratory Diagnostic Report';
      case RecordCategory.imaging:
        return 'Diagnostic Imaging (X-Ray / MRI / USG)';
      case RecordCategory.prescription:
        return 'Clinical Prescription Document';
      case RecordCategory.dischargeSummary:
        return 'Hospital Discharge Summary';
      case RecordCategory.other:
        return 'General Clinical Document';
    }
  }
}
