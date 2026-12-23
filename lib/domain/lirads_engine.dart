import 'lirads_models.dart';

/// Evaluates threshold growth per ACR LI-RADS v2018:
/// >= 50% size increase of a mass in <= 6 months, or manual override.
bool computeThresholdGrowth(LiradsInput input) {
  if (input.manualThresholdGrowth) return true;
  final prior = input.priorSizeMm;
  final months = input.monthsSincePrior;
  if (prior == null || prior <= 0 || months == null || months <= 0) {
    return false;
  }
  if (months > 6.0) return false;
  final growthRatio = (input.sizeMm - prior) / prior;
  return growthRatio >= 0.50;
}

/// Deterministic ACR LI-RADS CT/MRI v2018 evaluation engine.
LiradsResult evaluateLiradsV2018(LiradsInput input) {
  final trace = <String>[];
  final thresholdGrowth = computeThresholdGrowth(input);

  // 1. Eligibility gates
  if (!input.isAtRiskAdult) {
    trace.add('Eligibility failed: patient is not an at-risk adult.');
    return LiradsResult(
      category: LiradsCategory.notApplicable,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'eligibility_not_at_risk_adult',
      trace: trace,
    );
  }
  if (input.isBiopsyProven) {
    trace.add('Eligibility failed: observation is already biopsy-proven.');
    return LiradsResult(
      category: LiradsCategory.notApplicable,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'eligibility_biopsy_proven',
      trace: trace,
    );
  }
  if (input.isTreatedLesion) {
    trace.add('Observation is treated: routing to LI-RADS TRA.');
    return LiradsResult(
      category: LiradsCategory.routeToTra,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'eligibility_treated_lesion_tra',
      trace: trace,
    );
  }

  // 2. Pre-table overrides
  if (!input.hasAdequateArterialPhase) {
    trace.add('Pre-table override: missing/uninterpretable arterial phase -> LR-NC.');
    return LiradsResult(
      category: LiradsCategory.lrNc,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'override_missing_arterial_phase',
      trace: trace,
    );
  }
  if (input.hasDefiniteTumorInVein) {
    trace.add('Pre-table override: definite tumor in vein -> LR-TIV.');
    return LiradsResult(
      category: LiradsCategory.lrTiv,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'override_tumor_in_vein',
      trace: trace,
    );
  }
  if (input.isDefinitelyBenign) {
    trace.add('Pre-table override: definitely benign -> LR-1.');
    return LiradsResult(
      category: LiradsCategory.lr1,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'override_definitely_benign',
      trace: trace,
    );
  }
  if (input.isProbablyBenign) {
    trace.add('Pre-table override: probably benign -> LR-2.');
    return LiradsResult(
      category: LiradsCategory.lr2,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'override_probably_benign',
      trace: trace,
    );
  }
  if (input.hasRimAphe || input.hasOtherLrMFeatures) {
    trace.add('Pre-table override: targetoid/LR-M features present -> LR-M.');
    return LiradsResult(
      category: LiradsCategory.lrM,
      computedThresholdGrowth: thresholdGrowth,
      appliedRule: 'override_lr_m',
      trace: trace,
    );
  }

  // 3. CT/MRI Diagnostic Table
  final additionalFeatures = (input.hasNonperipheralWashout ? 1 : 0) +
      (input.hasEnhancingCapsule ? 1 : 0) +
      (thresholdGrowth ? 1 : 0);

  late LiradsCategory tableCategory;
  late String rule;

  if (!input.hasNonrimAphe) {
    if (input.sizeMm < 20.0) {
      if (additionalFeatures <= 1) {
        tableCategory = LiradsCategory.lr3;
        rule = 'table_no_aphe_lt20_lte1_features';
      } else {
        tableCategory = LiradsCategory.lr4;
        rule = 'table_no_aphe_lt20_gte2_features';
      }
    } else {
      if (additionalFeatures == 0) {
        tableCategory = LiradsCategory.lr3;
        rule = 'table_no_aphe_gte20_0_features';
      } else {
        tableCategory = LiradsCategory.lr4;
        rule = 'table_no_aphe_gte20_gte1_features';
      }
    }
  } else {
    if (input.sizeMm < 10.0) {
      if (additionalFeatures == 0) {
        tableCategory = LiradsCategory.lr3;
        rule = 'table_aphe_lt10_0_features';
      } else {
        tableCategory = LiradsCategory.lr4;
        rule = 'table_aphe_lt10_gte1_features';
      }
    } else if (input.sizeMm < 20.0) {
      if (additionalFeatures == 0) {
        tableCategory = LiradsCategory.lr3;
        rule = 'table_aphe_10_to_19_0_features';
      } else if (additionalFeatures == 1) {
        if (input.hasEnhancingCapsule &&
            !input.hasNonperipheralWashout &&
            !thresholdGrowth) {
          tableCategory = LiradsCategory.lr4;
          rule = 'table_aphe_10_to_19_capsule_only';
        } else {
          tableCategory = LiradsCategory.lr5;
          rule = 'table_aphe_10_to_19_washout_or_growth';
        }
      } else {
        tableCategory = LiradsCategory.lr5;
        rule = 'table_aphe_10_to_19_gte2_features';
      }
    } else {
      if (additionalFeatures == 0) {
        tableCategory = LiradsCategory.lr4;
        rule = 'table_aphe_gte20_0_features';
      } else {
        tableCategory = LiradsCategory.lr5;
        rule = 'table_aphe_gte20_gte1_features';
      }
    }
  }
  trace.add('Diagnostic table result: ${tableCategory.label} ($rule).');

  // 4. Ancillary features (only adjust LR-1..LR-4; cannot upgrade LR-4 to LR-5)
  var finalCategory = tableCategory;
  var finalRule = rule;

  if (input.ancillaryFavorsMalignancy && input.ancillaryFavorsBenignity) {
    finalRule = 'ancillary_conflicting_unchanged';
    trace.add('Conflicting ancillary features: category unchanged (${finalCategory.label}).');
  } else if (input.ancillaryFavorsMalignancy) {
    finalCategory = _upgradeCappedAtLr4(finalCategory);
    finalRule = 'ancillary_upgrade_capped_lr4';
    trace.add('Ancillary features favor malignancy: ${finalCategory.label} (capped at LR-4).');
  } else if (input.ancillaryFavorsBenignity) {
    finalCategory = _downgradeFlooredAtLr1(finalCategory);
    finalRule = 'ancillary_downgrade_floored_lr1';
    trace.add('Ancillary features favor benignity: ${finalCategory.label} (floored at LR-1).');
  }

  // 5. Tie-break toward lower certainty (closer to LR-3)
  if (input.tieBreakLowerCertainty) {
    finalCategory = _applyLowerCertaintyTieBreak(finalCategory);
    finalRule = 'tie_break_lower_certainty';
    trace.add('Tie-break toward lower certainty: ${finalCategory.label}.');
  }

  return LiradsResult(
    category: finalCategory,
    computedThresholdGrowth: thresholdGrowth,
    appliedRule: finalRule,
    trace: trace,
  );
}

LiradsCategory _upgradeCappedAtLr4(LiradsCategory category) {
  switch (category) {
    case LiradsCategory.lr1:
      return LiradsCategory.lr2;
    case LiradsCategory.lr2:
      return LiradsCategory.lr3;
    case LiradsCategory.lr3:
      return LiradsCategory.lr4;
    case LiradsCategory.lr4:
    case LiradsCategory.lr5:
      return category;
    default:
      return category;
  }
}

LiradsCategory _downgradeFlooredAtLr1(LiradsCategory category) {
  switch (category) {
    case LiradsCategory.lr5:
      return LiradsCategory.lr4;
    case LiradsCategory.lr4:
      return LiradsCategory.lr3;
    case LiradsCategory.lr3:
      return LiradsCategory.lr2;
    case LiradsCategory.lr2:
    case LiradsCategory.lr1:
      return LiradsCategory.lr1;
    default:
      return category;
  }
}

LiradsCategory _applyLowerCertaintyTieBreak(LiradsCategory category) {
  switch (category) {
    case LiradsCategory.lr5:
      return LiradsCategory.lr4;
    case LiradsCategory.lr4:
      return LiradsCategory.lr3;
    case LiradsCategory.lr1:
      return LiradsCategory.lr2;
    case LiradsCategory.lr2:
      return LiradsCategory.lr3;
    default:
      return category;
  }
}
