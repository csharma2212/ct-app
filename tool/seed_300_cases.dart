import 'dart:math';

import 'package:ct_app/domain/lirads_engine.dart';
import 'package:ct_app/domain/lirads_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<void> main() async {
  sqfliteFfiInit();
  final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);

  await db.execute('''
    CREATE TABLE cases (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      case_code TEXT NOT NULL,
      segment TEXT NOT NULL,
      size_mm REAL NOT NULL,
      category TEXT NOT NULL,
      note TEXT NOT NULL
    );
  ''');

  await db.execute('''
    CREATE VIRTUAL TABLE cases_fts USING fts5(
      case_code,
      segment,
      category,
      note,
      content='cases',
      content_rowid='id'
    );
  ''');

  const segments = ['I', 'II', 'III', 'IVa', 'IVb', 'V', 'VI', 'VII', 'VIII'];
  final rng = Random(42);
  final swInsert = Stopwatch()..start();

  await db.transaction((txn) async {
    for (var i = 1; i <= 300; i++) {
      final segment = segments[i % segments.length];
      final sizeMm = 8.0 + rng.nextInt(28).toDouble();
      final hasAphe = rng.nextBool();
      final hasWashout = rng.nextBool();
      final hasCapsule = rng.nextBool();

      final result = evaluateLiradsV2018(
        LiradsInput(
          isAtRiskAdult: true,
          isBiopsyProven: false,
          isTreatedLesion: false,
          hasAdequateArterialPhase: true,
          hasDefiniteTumorInVein: false,
          isDefinitelyBenign: false,
          isProbablyBenign: false,
          hasRimAphe: false,
          hasOtherLrMFeatures: false,
          couinaudSegment: segment,
          sizeMm: sizeMm,
          hasNonrimAphe: hasAphe,
          hasNonperipheralWashout: hasWashout,
          hasEnhancingCapsule: hasCapsule,
        ),
      );

      final code = 'SYN-${i.toString().padLeft(3, '0')}';
      final note = 'Synthetic lesion in segment $segment measuring ${sizeMm.toStringAsFixed(1)} mm (${result.category.label})';

      final rowId = await txn.insert('cases', {
        'case_code': code,
        'segment': segment,
        'size_mm': sizeMm,
        'category': result.category.label,
        'note': note,
      });

      await txn.insert('cases_fts', {
        'rowid': rowId,
        'case_code': code,
        'segment': segment,
        'category': result.category.label,
        'note': note,
      });
    }
  });
  swInsert.stop();

  final swSearch = Stopwatch()..start();
  final matches = await db.rawQuery(
    "SELECT case_code, segment, category FROM cases_fts WHERE cases_fts MATCH 'VI AND \"LR-5\"';",
  );
  swSearch.stop();

  print('Seeded 300 synthetic cases in ${swInsert.elapsedMilliseconds} ms.');
  print('FTS5 query matched ${matches.length} records in ${swSearch.elapsedMilliseconds} ms.');

  await db.close();
}
