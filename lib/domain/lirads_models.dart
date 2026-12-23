/// Pure Dart models for ACR LI-RADS CT/MRI v2018 evaluation.
/// Zero Flutter imports so domain logic runs on any Dart VM.

enum LiradsCategory {
  notApplicable('Not Applicable'),
  routeToTra('Route to TRA'),
  lrNc('LR-NC'),
  lrTiv('LR-TIV'),
  lr1('LR-1'),
  lr2('LR-2'),
  lr3('LR-3'),
  lr4('LR-4'),
  lr5('LR-5'),
  lrM('LR-M');

  const LiradsCategory(this.label);

  final String label;

  static LiradsCategory fromLabel(String value) {
    return LiradsCategory.values.firstWhere(
      (c) => c.label == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown LI-RADS category'),
    );
  }
}

class LiradsInput {
  const LiradsInput({
    required this.isAtRiskAdult,
    required this.isBiopsyProven,
    required this.isTreatedLesion,
    required this.hasAdequateArterialPhase,
    required this.hasDefiniteTumorInVein,
    required this.isDefinitelyBenign,
    required this.isProbablyBenign,
    required this.hasRimAphe,
    required this.hasOtherLrMFeatures,
    required this.couinaudSegment,
    required this.sizeMm,
    this.priorSizeMm,
    this.monthsSincePrior,
    this.manualThresholdGrowth = false,
    required this.hasNonrimAphe,
    required this.hasNonperipheralWashout,
    required this.hasEnhancingCapsule,
    this.ancillaryFavorsMalignancy = false,
    this.ancillaryFavorsBenignity = false,
    this.tieBreakLowerCertainty = false,
  });

  final bool isAtRiskAdult;
  final bool isBiopsyProven;
  final bool isTreatedLesion;
  final bool hasAdequateArterialPhase;
  final bool hasDefiniteTumorInVein;
  final bool isDefinitelyBenign;
  final bool isProbablyBenign;
  final bool hasRimAphe;
  final bool hasOtherLrMFeatures;
  final String couinaudSegment;
  final double sizeMm;
  final double? priorSizeMm;
  final double? monthsSincePrior;
  final bool manualThresholdGrowth;
  final bool hasNonrimAphe;
  final bool hasNonperipheralWashout;
  final bool hasEnhancingCapsule;
  final bool ancillaryFavorsMalignancy;
  final bool ancillaryFavorsBenignity;
  final bool tieBreakLowerCertainty;

  factory LiradsInput.fromJson(Map<String, dynamic> json) {
    return LiradsInput(
      isAtRiskAdult: json['isAtRiskAdult'] as bool,
      isBiopsyProven: json['isBiopsyProven'] as bool,
      isTreatedLesion: json['isTreatedLesion'] as bool,
      hasAdequateArterialPhase: json['hasAdequateArterialPhase'] as bool,
      hasDefiniteTumorInVein: json['hasDefiniteTumorInVein'] as bool,
      isDefinitelyBenign: json['isDefinitelyBenign'] as bool,
      isProbablyBenign: json['isProbablyBenign'] as bool,
      hasRimAphe: json['hasRimAphe'] as bool,
      hasOtherLrMFeatures: json['hasOtherLrMFeatures'] as bool,
      couinaudSegment: json['couinaudSegment'] as String,
      sizeMm: (json['sizeMm'] as num).toDouble(),
      priorSizeMm: (json['priorSizeMm'] as num?)?.toDouble(),
      monthsSincePrior: (json['monthsSincePrior'] as num?)?.toDouble(),
      manualThresholdGrowth: (json['manualThresholdGrowth'] as bool?) ?? false,
      hasNonrimAphe: json['hasNonrimAphe'] as bool,
      hasNonperipheralWashout: json['hasNonperipheralWashout'] as bool,
      hasEnhancingCapsule: json['hasEnhancingCapsule'] as bool,
      ancillaryFavorsMalignancy: (json['ancillaryFavorsMalignancy'] as bool?) ?? false,
      ancillaryFavorsBenignity: (json['ancillaryFavorsBenignity'] as bool?) ?? false,
      tieBreakLowerCertainty: (json['tieBreakLowerCertainty'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'isAtRiskAdult': isAtRiskAdult,
        'isBiopsyProven': isBiopsyProven,
        'isTreatedLesion': isTreatedLesion,
        'hasAdequateArterialPhase': hasAdequateArterialPhase,
        'hasDefiniteTumorInVein': hasDefiniteTumorInVein,
        'isDefinitelyBenign': isDefinitelyBenign,
        'isProbablyBenign': isProbablyBenign,
        'hasRimAphe': hasRimAphe,
        'hasOtherLrMFeatures': hasOtherLrMFeatures,
        'couinaudSegment': couinaudSegment,
        'sizeMm': sizeMm,
        'priorSizeMm': priorSizeMm,
        'monthsSincePrior': monthsSincePrior,
        'manualThresholdGrowth': manualThresholdGrowth,
        'hasNonrimAphe': hasNonrimAphe,
        'hasNonperipheralWashout': hasNonperipheralWashout,
        'hasEnhancingCapsule': hasEnhancingCapsule,
        'ancillaryFavorsMalignancy': ancillaryFavorsMalignancy,
        'ancillaryFavorsBenignity': ancillaryFavorsBenignity,
        'tieBreakLowerCertainty': tieBreakLowerCertainty,
      };
}

class LiradsResult {
  const LiradsResult({
    required this.category,
    required this.computedThresholdGrowth,
    required this.appliedRule,
    required this.trace,
  });

  final LiradsCategory category;
  final bool computedThresholdGrowth;
  final String appliedRule;
  final List<String> trace;
}
