import 'package:alchemist/alchemist.dart';
import 'package:ct_app/domain/lirads_engine.dart';
import 'package:ct_app/domain/lirads_models.dart';
import 'package:ct_app/ui/widgets/lirads_summary_card.dart';
import 'package:flutter/material.dart';

void main() {
  const lr5Input = LiradsInput(
    isAtRiskAdult: true,
    isBiopsyProven: false,
    isTreatedLesion: false,
    hasAdequateArterialPhase: true,
    hasDefiniteTumorInVein: false,
    isDefinitelyBenign: false,
    isProbablyBenign: false,
    hasRimAphe: false,
    hasOtherLrMFeatures: false,
    couinaudSegment: 'VI',
    sizeMm: 24.0,
    hasNonrimAphe: true,
    hasNonperipheralWashout: true,
    hasEnhancingCapsule: true,
  );

  const tivInput = LiradsInput(
    isAtRiskAdult: true,
    isBiopsyProven: false,
    isTreatedLesion: false,
    hasAdequateArterialPhase: true,
    hasDefiniteTumorInVein: true,
    isDefinitelyBenign: false,
    isProbablyBenign: false,
    hasRimAphe: false,
    hasOtherLrMFeatures: false,
    couinaudSegment: 'II',
    sizeMm: 6.0,
    hasNonrimAphe: false,
    hasNonperipheralWashout: false,
    hasEnhancingCapsule: false,
  );

  goldenTest(
    'LiradsSummaryCard renders LR-5, locked LR-TIV, 1.5x scale, and Dark theme',
    fileName: 'lirads_summary_card',
    builder: () => GoldenTestGroup(
      columns: 2,
      children: [
        GoldenTestScenario(
          name: 'LR-5 Light',
          child: SizedBox(
            width: 340,
            child: LiradsSummaryCard(
              input: lr5Input,
              result: evaluateLiradsV2018(lr5Input),
            ),
          ),
        ),
        GoldenTestScenario(
          name: 'LR-TIV Locked',
          child: SizedBox(
            width: 340,
            child: LiradsSummaryCard(
              input: tivInput,
              result: evaluateLiradsV2018(tivInput),
              lockExplanation: 'LR-TIV override active: APHE/washout/capsule chips are locked.',
            ),
          ),
        ),
        GoldenTestScenario(
          name: 'LR-5 1.5x TextScaler',
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: SizedBox(
              width: 340,
              child: LiradsSummaryCard(
                input: lr5Input,
                result: evaluateLiradsV2018(lr5Input),
              ),
            ),
          ),
        ),
        GoldenTestScenario(
          name: 'LR-5 Dark Theme',
          child: Theme(
            data: ThemeData(
              colorSchemeSeed: Colors.teal,
              useMaterial3: true,
              brightness: Brightness.dark,
            ),
            child: SizedBox(
              width: 340,
              child: LiradsSummaryCard(
                input: lr5Input,
                result: evaluateLiradsV2018(lr5Input),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
