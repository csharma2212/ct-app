import 'dart:convert';
import 'dart:io';

import 'package:ct_app/services/ocr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final raw = File('assets/test_data/ocr_samples.json').readAsStringSync();
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final samples = (decoded['samples'] as List<dynamic>).cast<Map<String, dynamic>>();

  group('Dirty OCR Text Fixtures (${samples.length} samples)', () {
    for (final sample in samples) {
      final id = sample['id'] as String;
      final rawText = sample['rawText'] as String;
      final expected = sample['expected'] as Map<String, dynamic>;

      test('$id: "$rawText"', () {
        final parsed = OcrParser.parse(rawText);

        expect(parsed.segment, expected['segment']);
        expect(parsed.sizeMm, expected['sizeMm']);
        expect(parsed.unitNormalizedFrom, expected['unitNormalizedFrom']);
        expect(parsed.priorDateIso, expected['priorDateIso']);
      });
    }
  });
}
