import 'package:ct_app/domain/lirads_models.dart';
import 'package:ct_app/ui/case_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

const List<String> _couinaudSegments = [
  'I',
  'II',
  'III',
  'IVa',
  'IVb',
  'V',
  'VI',
  'VII',
  'VIII',
];

class TapTargetChip extends StatelessWidget {
  const TapTargetChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: enabled ? (_) => onTap?.call() : null,
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}

class EligibilityGateCard extends StatelessWidget {
  const EligibilityGateCard({super.key, required this.controller});

  final CaseController controller;

  @override
  Widget build(BuildContext context) {
    final input = controller.input;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1. Eligibility & Phase Gate',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('At-risk adult (cirrhosis / HBV / prior HCC)'),
              value: input.isAtRiskAdult,
              onChanged: (v) => controller.updateInput(_copy(input, isAtRiskAdult: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Adequate arterial phase present'),
              value: input.hasAdequateArterialPhase,
              onChanged: (v) =>
                  controller.updateInput(_copy(input, hasAdequateArterialPhase: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Previously treated lesion (Route to TRA)'),
              value: input.isTreatedLesion,
              onChanged: (v) => controller.updateInput(_copy(input, isTreatedLesion: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Biopsy-proven observation'),
              value: input.isBiopsyProven,
              onChanged: (v) => controller.updateInput(_copy(input, isBiopsyProven: v)),
            ),
          ],
        ),
      ),
    );
  }
}

class ObservationAnatomyCard extends StatefulWidget {
  const ObservationAnatomyCard({super.key, required this.controller});

  final CaseController controller;

  @override
  State<ObservationAnatomyCard> createState() => _ObservationAnatomyCardState();
}

class _ObservationAnatomyCardState extends State<ObservationAnatomyCard> {
  late final TextEditingController _sizeCtrl;
  late final TextEditingController _priorSizeCtrl;
  late final TextEditingController _monthsCtrl;

  @override
  void initState() {
    super.initState();
    _sizeCtrl = TextEditingController(
      text: widget.controller.displayedSize.toStringAsFixed(1),
    );
    _priorSizeCtrl = TextEditingController(
      text: widget.controller.input.priorSizeMm?.toStringAsFixed(1) ?? '',
    );
    _monthsCtrl = TextEditingController(
      text: widget.controller.input.monthsSincePrior?.toStringAsFixed(1) ?? '',
    );
  }

  @override
  void dispose() {
    _sizeCtrl.dispose();
    _priorSizeCtrl.dispose();
    _monthsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final input = c.input;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '2. Observation & Anatomy',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text('Couinaud Segment', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _couinaudSegments.map((seg) {
                return TapTargetChip(
                  label: seg,
                  selected: input.couinaudSegment == seg,
                  onTap: () => c.updateInput(_copy(input, couinaudSegment: seg)),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sizeCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Size (${c.sizeUnit.name})',
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val);
                      if (parsed != null) c.setRawSizeInput(parsed);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<SizeUnit>(
                  segments: const [
                    ButtonSegment(value: SizeUnit.mm, label: Text('mm')),
                    ButtonSegment(value: SizeUnit.cm, label: Text('cm')),
                  ],
                  selected: {c.sizeUnit},
                  onSelectionChanged: (s) {
                    c.setSizeUnit(s.first);
                    _sizeCtrl.text = c.displayedSize.toStringAsFixed(1);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  label: Text(
                    c.sizeConfirmed
                        ? 'Confirmed: ${input.sizeMm.toStringAsFixed(1)} mm'
                        : 'Confirm ${input.sizeMm.toStringAsFixed(1)} mm',
                  ),
                  avatar: Icon(
                    c.sizeConfirmed ? Icons.check_circle : Icons.help_outline,
                    size: 18,
                  ),
                  onPressed: c.confirmSize,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priorSizeCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Prior size (mm)',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val);
                      c.updateInput(_copy(input, priorSizeMm: parsed, clearPrior: val.isEmpty));
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _monthsCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Months ago',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (val) {
                      final parsed = double.tryParse(val);
                      c.updateInput(
                        _copy(input, monthsSincePrior: parsed, clearMonths: val.isEmpty),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class OverridesFeaturesCard extends StatelessWidget {
  const OverridesFeaturesCard({super.key, required this.controller});

  final CaseController controller;

  @override
  Widget build(BuildContext context) {
    final input = controller.input;
    final locked = controller.isTableLocked;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '3. Overrides & Phase Features',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('Pre-Table Overrides', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TapTargetChip(
                  label: 'Tumor in Vein (LR-TIV)',
                  selected: input.hasDefiniteTumorInVein,
                  onTap: () => controller.updateInput(
                    _copy(input, hasDefiniteTumorInVein: !input.hasDefiniteTumorInVein),
                  ),
                ),
                TapTargetChip(
                  label: 'Definitely Benign (LR-1)',
                  selected: input.isDefinitelyBenign,
                  onTap: () => controller.updateInput(
                    _copy(
                      input,
                      isDefinitelyBenign: !input.isDefinitelyBenign,
                      isProbablyBenign: false,
                    ),
                  ),
                ),
                TapTargetChip(
                  label: 'Probably Benign (LR-2)',
                  selected: input.isProbablyBenign,
                  onTap: () => controller.updateInput(
                    _copy(
                      input,
                      isProbablyBenign: !input.isProbablyBenign,
                      isDefinitelyBenign: false,
                    ),
                  ),
                ),
                TapTargetChip(
                  label: 'Rim APHE / LR-M',
                  selected: input.hasRimAphe || input.hasOtherLrMFeatures,
                  onTap: () => controller.updateInput(
                    _copy(
                      input,
                      hasRimAphe: !(input.hasRimAphe || input.hasOtherLrMFeatures),
                      hasOtherLrMFeatures: false,
                    ),
                  ),
                ),
              ],
            ),
            if (controller.lockExplanation != null) ...[
              const SizedBox(height: 10),
              Text(
                controller.lockExplanation!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
            const SizedBox(height: 14),
            Text('Major Features', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Opacity(
              opacity: locked ? 0.45 : 1.0,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TapTargetChip(
                    label: 'Nonrim APHE',
                    selected: input.hasNonrimAphe,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(input, hasNonrimAphe: !input.hasNonrimAphe),
                    ),
                  ),
                  TapTargetChip(
                    label: 'Nonperipheral Washout',
                    selected: input.hasNonperipheralWashout,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(input, hasNonperipheralWashout: !input.hasNonperipheralWashout),
                    ),
                  ),
                  TapTargetChip(
                    label: 'Enhancing Capsule',
                    selected: input.hasEnhancingCapsule,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(input, hasEnhancingCapsule: !input.hasEnhancingCapsule),
                    ),
                  ),
                  TapTargetChip(
                    label: 'Manual Threshold Growth',
                    selected: input.manualThresholdGrowth,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(input, manualThresholdGrowth: !input.manualThresholdGrowth),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Ancillary & Tie-Break', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Opacity(
              opacity: locked ? 0.45 : 1.0,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TapTargetChip(
                    label: 'Favors Malignancy',
                    selected: input.ancillaryFavorsMalignancy,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(
                        input,
                        ancillaryFavorsMalignancy: !input.ancillaryFavorsMalignancy,
                      ),
                    ),
                  ),
                  TapTargetChip(
                    label: 'Favors Benignity',
                    selected: input.ancillaryFavorsBenignity,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(
                        input,
                        ancillaryFavorsBenignity: !input.ancillaryFavorsBenignity,
                      ),
                    ),
                  ),
                  TapTargetChip(
                    label: 'Tie-Break Lower Certainty',
                    selected: input.tieBreakLowerCertainty,
                    enabled: !locked,
                    onTap: () => controller.updateInput(
                      _copy(
                        input,
                        tieBreakLowerCertainty: !input.tieBreakLowerCertainty,
                      ),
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

class ShorthandOcrCard extends StatefulWidget {
  const ShorthandOcrCard({super.key, required this.controller});

  final CaseController controller;

  @override
  State<ShorthandOcrCard> createState() => _ShorthandOcrCardState();
}

class _ShorthandOcrCardState extends State<ShorthandOcrCard> {
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController(text: widget.controller.shorthandNote);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '4. Shorthand Note / OCR Import',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Passed only to the prose layer — never alters the deterministic category.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Optional shorthand clinical note...',
                border: OutlineInputBorder(),
              ),
              onChanged: widget.controller.updateShorthandNote,
            ),
            if (!kIsWeb) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Parse Prior Snippet (OCR)'),
                onPressed: () {
                  final parsed = widget.controller.applyOcrSnippet(_noteCtrl.text);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'OCR extracted: Seg ${parsed.segment ?? '-'}, '
                        'Prior ${parsed.sizeMm?.toStringAsFixed(1) ?? '-'} mm',
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

LiradsInput _copy(
  LiradsInput base, {
  bool? isAtRiskAdult,
  bool? isBiopsyProven,
  bool? isTreatedLesion,
  bool? hasAdequateArterialPhase,
  bool? hasDefiniteTumorInVein,
  bool? isDefinitelyBenign,
  bool? isProbablyBenign,
  bool? hasRimAphe,
  bool? hasOtherLrMFeatures,
  String? couinaudSegment,
  double? priorSizeMm,
  bool clearPrior = false,
  double? monthsSincePrior,
  bool clearMonths = false,
  bool? manualThresholdGrowth,
  bool? hasNonrimAphe,
  bool? hasNonperipheralWashout,
  bool? hasEnhancingCapsule,
  bool? ancillaryFavorsMalignancy,
  bool? ancillaryFavorsBenignity,
  bool? tieBreakLowerCertainty,
}) {
  return LiradsInput(
    isAtRiskAdult: isAtRiskAdult ?? base.isAtRiskAdult,
    isBiopsyProven: isBiopsyProven ?? base.isBiopsyProven,
    isTreatedLesion: isTreatedLesion ?? base.isTreatedLesion,
    hasAdequateArterialPhase: hasAdequateArterialPhase ?? base.hasAdequateArterialPhase,
    hasDefiniteTumorInVein: hasDefiniteTumorInVein ?? base.hasDefiniteTumorInVein,
    isDefinitelyBenign: isDefinitelyBenign ?? base.isDefinitelyBenign,
    isProbablyBenign: isProbablyBenign ?? base.isProbablyBenign,
    hasRimAphe: hasRimAphe ?? base.hasRimAphe,
    hasOtherLrMFeatures: hasOtherLrMFeatures ?? base.hasOtherLrMFeatures,
    couinaudSegment: couinaudSegment ?? base.couinaudSegment,
    sizeMm: base.sizeMm,
    priorSizeMm: clearPrior ? null : (priorSizeMm ?? base.priorSizeMm),
    monthsSincePrior: clearMonths ? null : (monthsSincePrior ?? base.monthsSincePrior),
    manualThresholdGrowth: manualThresholdGrowth ?? base.manualThresholdGrowth,
    hasNonrimAphe: hasNonrimAphe ?? base.hasNonrimAphe,
    hasNonperipheralWashout: hasNonperipheralWashout ?? base.hasNonperipheralWashout,
    hasEnhancingCapsule: hasEnhancingCapsule ?? base.hasEnhancingCapsule,
    ancillaryFavorsMalignancy:
        ancillaryFavorsMalignancy ?? base.ancillaryFavorsMalignancy,
    ancillaryFavorsBenignity: ancillaryFavorsBenignity ?? base.ancillaryFavorsBenignity,
    tieBreakLowerCertainty: tieBreakLowerCertainty ?? base.tieBreakLowerCertainty,
  );
}
