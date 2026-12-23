import 'dart:async';

import 'package:ct_app/data/case_repository.dart';
import 'package:ct_app/domain/lirads_engine.dart';
import 'package:ct_app/domain/lirads_models.dart';
import 'package:ct_app/services/ocr_parser.dart';
import 'package:flutter/foundation.dart';

enum SizeUnit { mm, cm }

class CaseSnapshot {
  const CaseSnapshot({
    required this.input,
    required this.sizeUnit,
    required this.sizeConfirmed,
    required this.shorthandNote,
  });

  final LiradsInput input;
  final SizeUnit sizeUnit;
  final bool sizeConfirmed;
  final String shorthandNote;
}

class CaseController extends ChangeNotifier {
  CaseController({CaseRepository? repository}) : _repository = repository;

  final CaseRepository? _repository;
  Timer? _autosaveTimer;

  static const LiradsInput defaultInput = LiradsInput(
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

  LiradsInput _input = defaultInput;
  SizeUnit _sizeUnit = SizeUnit.mm;
  bool _sizeConfirmed = true;
  String _shorthandNote = '';
  bool _isOfflineMode = true;
  int _pendingJobsCount = 0;
  DateTime? _lastSavedAt;

  LiradsInput get input => _input;
  SizeUnit get sizeUnit => _sizeUnit;
  bool get sizeConfirmed => _sizeConfirmed;
  String get shorthandNote => _shorthandNote;
  bool get isOfflineMode => _isOfflineMode;
  int get pendingJobsCount => _pendingJobsCount;
  DateTime? get lastSavedAt => _lastSavedAt;

  LiradsResult get result => evaluateLiradsV2018(_input);

  double get displayedSize =>
      _sizeUnit == SizeUnit.mm ? _input.sizeMm : _input.sizeMm / 10.0;

  bool get isTableLocked =>
      !_input.isAtRiskAdult ||
      _input.isBiopsyProven ||
      _input.isTreatedLesion ||
      !_input.hasAdequateArterialPhase ||
      _input.hasDefiniteTumorInVein ||
      _input.isDefinitelyBenign ||
      _input.isProbablyBenign ||
      _input.hasRimAphe ||
      _input.hasOtherLrMFeatures;

  String? get lockExplanation {
    if (!_input.isAtRiskAdult) return 'Not Applicable: patient is not an at-risk adult.';
    if (_input.isBiopsyProven) return 'Not Applicable: observation is already biopsy-proven.';
    if (_input.isTreatedLesion) return 'Treated lesion: routed to LI-RADS TRA.';
    if (!_input.hasAdequateArterialPhase) return 'LR-NC: arterial phase missing/uninterpretable.';
    if (_input.hasDefiniteTumorInVein) {
      return 'LR-TIV override active: APHE/washout/capsule chips are locked.';
    }
    if (_input.isDefinitelyBenign) {
      return 'LR-1 override active: APHE/washout/capsule chips are locked.';
    }
    if (_input.isProbablyBenign) {
      return 'LR-2 override active: APHE/washout/capsule chips are locked.';
    }
    if (_input.hasRimAphe || _input.hasOtherLrMFeatures) {
      return 'LR-M override active: targetoid/LR-M features override major table.';
    }
    return null;
  }

  Future<void> loadDraftIfAvailable() async {
    final repo = _repository;
    if (repo == null) return;
    final draft = await repo.loadLatestDraft();
    if (draft == null) return;
    _input = draft.input;
    _shorthandNote = draft.shorthandNote;
    _sizeConfirmed = true;
    notifyListeners();
  }

  void updateInput(LiradsInput next) {
    _input = next;
    notifyListeners();
    _scheduleAutosave();
  }

  void setSizeUnit(SizeUnit unit) {
    if (_sizeUnit == unit) return;
    _sizeUnit = unit;
    _sizeConfirmed = false;
    notifyListeners();
  }

  void setRawSizeInput(double rawValue) {
    final mm = _sizeUnit == SizeUnit.mm ? rawValue : rawValue * 10.0;
    _sizeConfirmed = true;
    updateInput(_copyWith(sizeMm: mm < 0 ? 0 : mm));
  }

  void confirmSize() {
    _sizeConfirmed = true;
    notifyListeners();
  }

  void updateShorthandNote(String note) {
    _shorthandNote = note;
    notifyListeners();
    _scheduleAutosave();
  }

  OcrParseResult applyOcrSnippet(String rawText) {
    final parsed = OcrParser.parse(rawText);
    var next = _input;
    if (parsed.segment != null) {
      next = _copyWithInput(next, couinaudSegment: parsed.segment);
    }
    if (parsed.sizeMm != null) {
      next = _copyWithInput(next, priorSizeMm: parsed.sizeMm);
    }
    _input = next;
    notifyListeners();
    _scheduleAutosave();
    return parsed;
  }

  void setBannerState({bool? offline, int? pendingJobs}) {
    if (offline != null) _isOfflineMode = offline;
    if (pendingJobs != null) _pendingJobsCount = pendingJobs;
    notifyListeners();
  }

  CaseSnapshot resetWithUndo() {
    final snapshot = CaseSnapshot(
      input: _input,
      sizeUnit: _sizeUnit,
      sizeConfirmed: _sizeConfirmed,
      shorthandNote: _shorthandNote,
    );
    _input = defaultInput;
    _sizeUnit = SizeUnit.mm;
    _sizeConfirmed = true;
    _shorthandNote = '';
    notifyListeners();
    _scheduleAutosave();
    return snapshot;
  }

  void restoreSnapshot(CaseSnapshot snapshot) {
    _input = snapshot.input;
    _sizeUnit = snapshot.sizeUnit;
    _sizeConfirmed = snapshot.sizeConfirmed;
    _shorthandNote = snapshot.shorthandNote;
    notifyListeners();
    _scheduleAutosave();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(milliseconds: 350), () async {
      final repo = _repository;
      if (repo == null) return;
      await repo.saveDraft(
        CaseRecord(
          caseCode: 'ACTIVE-DRAFT',
          input: _input,
          shorthandNote: _shorthandNote,
          category: result.category.label,
          updatedAtIso: DateTime.now().toIso8601String(),
        ),
      );
      _lastSavedAt = DateTime.now();
      notifyListeners();
    });
  }

  LiradsInput _copyWith({double? sizeMm}) => _copyWithInput(_input, sizeMm: sizeMm);

  static LiradsInput _copyWithInput(
    LiradsInput base, {
    String? couinaudSegment,
    double? sizeMm,
    double? priorSizeMm,
  }) {
    return LiradsInput(
      isAtRiskAdult: base.isAtRiskAdult,
      isBiopsyProven: base.isBiopsyProven,
      isTreatedLesion: base.isTreatedLesion,
      hasAdequateArterialPhase: base.hasAdequateArterialPhase,
      hasDefiniteTumorInVein: base.hasDefiniteTumorInVein,
      isDefinitelyBenign: base.isDefinitelyBenign,
      isProbablyBenign: base.isProbablyBenign,
      hasRimAphe: base.hasRimAphe,
      hasOtherLrMFeatures: base.hasOtherLrMFeatures,
      couinaudSegment: couinaudSegment ?? base.couinaudSegment,
      sizeMm: sizeMm ?? base.sizeMm,
      priorSizeMm: priorSizeMm ?? base.priorSizeMm,
      monthsSincePrior: base.monthsSincePrior,
      manualThresholdGrowth: base.manualThresholdGrowth,
      hasNonrimAphe: base.hasNonrimAphe,
      hasNonperipheralWashout: base.hasNonperipheralWashout,
      hasEnhancingCapsule: base.hasEnhancingCapsule,
      ancillaryFavorsMalignancy: base.ancillaryFavorsMalignancy,
      ancillaryFavorsBenignity: base.ancillaryFavorsBenignity,
      tieBreakLowerCertainty: base.tieBreakLowerCertainty,
    );
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    super.dispose();
  }
}
