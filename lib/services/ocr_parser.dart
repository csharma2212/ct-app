/// Pure Dart OCR text parser for extracting prior lesion segment, size (in mm),
/// and prior exam date from messy radiology report text.

class OcrParseResult {
  const OcrParseResult({
    this.segment,
    this.sizeMm,
    this.unitNormalizedFrom,
    this.priorDateIso,
  });

  final String? segment;
  final double? sizeMm;
  final String? unitNormalizedFrom;
  final String? priorDateIso;
}

class OcrParser {
  static final RegExp _segmentRegex = RegExp(
    r'\b(?:seg(?:ment)?\.?\s*|s)(VIII|VII|VI|IV[ab]|4[ab]|III|II|I|V|ll|Vl|[1-8])\b',
    caseSensitive: false,
  );

  static final RegExp _sizeRegex = RegExp(
    r'([0-9lO]+(?:\.[0-9lO]+)?)\s*(c\s*m|m\s*m)\b',
    caseSensitive: false,
  );

  static final RegExp _isoDateRegex = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b');
  static final RegExp _dmyDateRegex = RegExp(r'\b(\d{2})[/-](\d{2})[/-](\d{4})\b');
  static final RegExp _myDateRegex = RegExp(r'\b(\d{2})[/-](\d{4})\b');

  static OcrParseResult parse(String rawText) {
    return OcrParseResult(
      segment: _extractSegment(rawText),
      sizeMm: _extractSize(rawText).$1,
      unitNormalizedFrom: _extractSize(rawText).$2,
      priorDateIso: _extractDate(rawText),
    );
  }

  static String? _extractSegment(String text) {
    final match = _segmentRegex.firstMatch(text);
    if (match == null) return null;
    final token = match.group(1)!;
    switch (token.toLowerCase()) {
      case '1':
      case 'i':
        return 'I';
      case '2':
      case 'ii':
      case 'll':
        return 'II';
      case '3':
      case 'iii':
        return 'III';
      case '4a':
      case 'iva':
        return 'IVa';
      case '4b':
      case 'ivb':
        return 'IVb';
      case '5':
      case 'v':
        return 'V';
      case '6':
      case 'vi':
      case 'vl':
        return 'VI';
      case '7':
      case 'vii':
        return 'VII';
      case '8':
      case 'viii':
        return 'VIII';
      default:
        return token.toUpperCase();
    }
  }

  static (double?, String?) _extractSize(String text) {
    final match = _sizeRegex.firstMatch(text);
    if (match == null) return (null, null);

    final rawNum = match.group(1)!
        .replaceAll('l', '1')
        .replaceAll('O', '0')
        .replaceAll('o', '0');
    final value = double.tryParse(rawNum);
    if (value == null) return (null, null);

    final unit = match.group(2)!.replaceAll(RegExp(r'\s+'), '').toLowerCase();
    if (unit == 'cm') {
      final mm = double.parse((value * 10.0).toStringAsFixed(2));
      return (mm, 'cm');
    }
    return (value, 'mm');
  }

  static String? _extractDate(String text) {
    final iso = _isoDateRegex.firstMatch(text);
    if (iso != null) {
      return '${iso.group(1)}-${iso.group(2)}-${iso.group(3)}';
    }
    final dmy = _dmyDateRegex.firstMatch(text);
    if (dmy != null) {
      return '${dmy.group(3)}-${dmy.group(2)}-${dmy.group(1)}';
    }
    final my = _myDateRegex.firstMatch(text);
    if (my != null) {
      return '${my.group(2)}-${my.group(1)}-01';
    }
    return null;
  }
}
