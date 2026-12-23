import 'dart:typed_data';

import 'package:ct_app/domain/lirads_models.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class ReportFormatter {
  static String buildStructuredReport(
    LiradsInput input,
    LiradsResult result,
    String shorthandNote,
  ) {
    final features = <String>[
      if (input.hasNonrimAphe) 'Nonrim APHE',
      if (input.hasNonperipheralWashout) 'Nonperipheral washout',
      if (input.hasEnhancingCapsule) 'Enhancing capsule',
      if (result.computedThresholdGrowth) 'Threshold growth',
    ];

    final buffer = StringBuffer()
      ..writeln('TRIPLE-PHASE LIVER CT — STRUCTURED DRAFT (DE-IDENTIFIED)')
      ..writeln('Baseline: ACR LI-RADS® CT/MRI v2018 Core')
      ..writeln('')
      ..writeln('OBSERVATION:')
      ..writeln('• Location: Couinaud Segment ${input.couinaudSegment}')
      ..writeln('• Size: ${input.sizeMm.toStringAsFixed(1)} mm')
      ..writeln(
        '• Major Features: ${features.isEmpty ? 'None selected' : features.join(', ')}',
      );

    if (input.priorSizeMm != null && input.monthsSincePrior != null) {
      buffer.writeln(
        '• Prior Comparison: ${input.priorSizeMm!.toStringAsFixed(1)} mm '
        '(${input.monthsSincePrior!.toStringAsFixed(1)} months ago)',
      );
    }

    buffer
      ..writeln('')
      ..writeln('CATEGORIZATION:')
      ..writeln('• Category: ${result.category.label}')
      ..writeln('• Rule Applied: ${result.appliedRule}');

    if (shorthandNote.trim().isNotEmpty) {
      buffer
        ..writeln('')
        ..writeln('CLINICAL / SHORTHAND NOTE (Prose-only, non-binding):')
        ..writeln(shorthandNote.trim());
    }

    buffer
      ..writeln('')
      ..writeln('DISCLAIMER: Draft template only. Requires qualified radiologist verification.');

    return buffer.toString();
  }

  static String buildPatientSummary(LiradsInput input, LiradsResult result) {
    final explanation = switch (result.category) {
      LiradsCategory.lr1 =>
        'The scan shows a finding in liver segment ${input.couinaudSegment} that looks definitely benign (non-cancerous).',
      LiradsCategory.lr2 =>
        'The scan shows a small finding in liver segment ${input.couinaudSegment} that is probably benign (non-cancerous).',
      LiradsCategory.lr3 =>
        'The scan shows a ${input.sizeMm.toStringAsFixed(1)} mm spot in liver segment ${input.couinaudSegment} with intermediate features. Your doctor may recommend follow-up imaging.',
      LiradsCategory.lr4 =>
        'The scan shows a ${input.sizeMm.toStringAsFixed(1)} mm spot in liver segment ${input.couinaudSegment} that is suspicious and needs close review by your specialist.',
      LiradsCategory.lr5 =>
        'The scan shows a ${input.sizeMm.toStringAsFixed(1)} mm spot in liver segment ${input.couinaudSegment} with classic imaging features of hepatocellular carcinoma (HCC). Your care team will discuss next steps.',
      LiradsCategory.lrM =>
        'The scan shows a ${input.sizeMm.toStringAsFixed(1)} mm spot in liver segment ${input.couinaudSegment} with atypical features that require specialist evaluation.',
      LiradsCategory.lrTiv =>
        'The scan shows imaging features suggesting tumor involvement of a liver blood vessel. Your specialist will review this urgently.',
      LiradsCategory.lrNc =>
        'One or more required scan phases were incomplete, so the finding cannot be fully scored yet.',
      LiradsCategory.routeToTra =>
        'Because this area was previously treated, it should be evaluated using treatment-response criteria.',
      LiradsCategory.notApplicable =>
        'Standard LI-RADS scoring does not apply to this observation based on clinical eligibility.',
    };

    return 'PLAIN-LANGUAGE SUMMARY (Locked to ${result.category.label})\n\n'
        '$explanation\n\n'
        'Note: Please review this summary with your treating physician or radiologist.';
  }

  static Future<Uint8List> buildReportPdfBytes(
    LiradsInput input,
    LiradsResult result,
    String shorthandNote,
  ) async {
    final doc = pw.Document();
    final structured = buildStructuredReport(input, result, shorthandNote);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'CT Assistant — Structured Radiology Draft',
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                'Category: ${result.category.label} | Segment ${input.couinaudSegment} | ${input.sizeMm.toStringAsFixed(1)} mm',
                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
              ),
              pw.Divider(height: 24),
              pw.Text(
                structured,
                style: const pw.TextStyle(fontSize: 11, lineSpacing: 4),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }
}
