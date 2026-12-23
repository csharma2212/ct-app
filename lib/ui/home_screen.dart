import 'package:ct_app/ui/case_controller.dart';
import 'package:ct_app/ui/widgets/input_cards.dart';
import 'package:ct_app/ui/widgets/lirads_summary_card.dart';
import 'package:ct_app/ui/widgets/output_tabs.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.controller});

  final CaseController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('CT Assistant (LI-RADS v2018)'),
            actions: [
              IconButton(
                tooltip: 'Phase-Timing Checklist',
                icon: const Icon(Icons.timer_outlined),
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    builder: (_) => const PhaseTimingChecklistSheet(),
                  );
                },
              ),
              IconButton(
                tooltip: 'Reset Case',
                icon: const Icon(Icons.refresh),
                onPressed: () {
                  final snapshot = controller.resetWithUndo();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Case reset to defaults'),
                      action: SnackBarAction(
                        label: 'UNDO',
                        onPressed: () => controller.restoreSnapshot(snapshot),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _StatusBanners(controller: controller),
                const SizedBox(height: 8),
                LiradsSummaryCard(
                  input: controller.input,
                  result: controller.result,
                  lockExplanation: controller.lockExplanation,
                ),
                const SizedBox(height: 8),
                EligibilityGateCard(controller: controller),
                const SizedBox(height: 8),
                ObservationAnatomyCard(controller: controller),
                const SizedBox(height: 8),
                OverridesFeaturesCard(controller: controller),
                const SizedBox(height: 8),
                ShorthandOcrCard(controller: controller),
                const SizedBox(height: 8),
                OutputTabsCard(controller: controller),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusBanners extends StatelessWidget {
  const _StatusBanners({required this.controller});

  final CaseController controller;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (controller.isOfflineMode)
          Chip(
            avatar: Icon(Icons.cloud_off, size: 18, color: scheme.onSurfaceVariant),
            label: const Text('Offline Deterministic Mode'),
          ),
        if (controller.pendingJobsCount > 0)
          Chip(
            avatar: const Icon(Icons.sync, size: 18),
            label: Text('${controller.pendingJobsCount} pending background jobs'),
          ),
        const Chip(
          avatar: Icon(Icons.verified_user_outlined, size: 18),
          label: Text('Draft Only — Radiologist Verification Required'),
        ),
      ],
    );
  }
}
