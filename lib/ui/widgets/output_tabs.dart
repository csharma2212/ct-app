import 'package:ct_app/services/report_formatter.dart';
import 'package:ct_app/ui/case_controller.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class OutputTabsCard extends StatelessWidget {
  const OutputTabsCard({super.key, required this.controller});

  final CaseController controller;

  @override
  Widget build(BuildContext context) {
    final result = controller.result;
    final structured = ReportFormatter.buildStructuredReport(
      controller.input,
      result,
      controller.shorthandNote,
    );
    final patientSummary = ReportFormatter.buildPatientSummary(
      controller.input,
      result,
    );

    return DefaultTabController(
      length: 3,
      child: Card(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'Structured Draft'),
                Tab(text: 'Patient Summary'),
                Tab(text: 'PDF & Share'),
              ],
            ),
            SizedBox(
              height: 300,
              child: TabBarView(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(structured),
                  ),
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: SelectableText(patientSummary),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: PdfPreview(
                            canChangeOrientation: false,
                            canChangePageFormat: false,
                            canDebug: false,
                            build: (_) => ReportFormatter.buildReportPdfBytes(
                              controller.input,
                              result,
                              controller.shorthandNote,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          icon: const Icon(Icons.share),
                          label: const Text('One-Tap Share Draft'),
                          onPressed: () {
                            Share.share(structured, subject: 'CT Assistant Draft');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PhaseTimingChecklistSheet extends StatelessWidget {
  const PhaseTimingChecklistSheet({super.key});

  @override
  Widget build(BuildContext context) {
    const phases = [
      ('Non-Contrast', 'Baseline pre-contrast', 'Rule out hemorrhage, lipiodol, calcification'),
      ('Late Arterial', '~20–35 s post-injection', 'Hepatic artery enhanced; portal vein minimal'),
      ('Portal Venous', '~60–70 s post-injection', 'Peak liver parenchyma & portal vein enhancement'),
      ('Delayed / Equilibrium', '~3–5 min post-injection', 'Assess washout & enhancing capsule'),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Technologist Phase-Timing Checklist',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            ...phases.map(
              (p) => ListTile(
                dense: true,
                leading: const Icon(Icons.timer_outlined),
                title: Text('${p.$1} (${p.$2})'),
                subtitle: Text(p.$3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
