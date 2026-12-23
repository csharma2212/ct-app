import 'dart:convert';
import 'dart:io';

import 'package:ct_app/domain/lirads_engine.dart';
import 'package:ct_app/domain/lirads_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final raw = File('assets/test_data/lirads_v2018_cases.json').readAsStringSync();
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final cases = (decoded['cases'] as List<dynamic>).cast<Map<String, dynamic>>();

  group('LI-RADS v2018 Golden Rule Matrix (${cases.length} cases)', () {
    for (final testCase in cases) {
      final id = testCase['id'] as String;
      final description = testCase['description'] as String;
      final inputMap = testCase['input'] as Map<String, dynamic>;
      final expected = testCase['expected'] as Map<String, dynamic>;

      test('$id: $description', () {
        final input = LiradsInput.fromJson(inputMap);
        final result = evaluateLiradsV2018(input);

        expect(
          result.category.label,
          expected['category'],
          reason: 'Category mismatch for $id ($description). Trace: ${result.trace}',
        );
        expect(
          result.computedThresholdGrowth,
          expected['computedThresholdGrowth'],
          reason: 'Threshold growth mismatch for $id',
        );
        expect(
          result.appliedRule,
          expected['appliedRule'],
          reason: 'Applied rule mismatch for $id',
        );
      });
    }
  });
}
