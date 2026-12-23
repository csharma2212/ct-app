# ct-app

3-Phase Liver CT Assistant App (LI-RADS® v2018) — Phased Build Plan
A local-first Flutter application that converts minimal, low-tech user taps and optional shorthand notes into standardized radiology report drafts, plain-language patient summaries, and printable PDFs.

Clinical Baseline: ACR LI-RADS® CT/MRI v2018 Core (untreated observations in eligible at-risk adults), extensible to TRA v2024, pancreas, and renal templates. Core Pattern: Deterministic Dart rule engine first (offline, auditable) + optional locked LLM prose/patient-summary layer second.

Timeline Overview (~4–5 Weeks Solo, Part-Time)
Phase	Est. Effort	Primary Deliverable	Exit Gate
Phase 0: Skeleton & Dev Setup	1–2 days	Repo, packages, folder boundaries	Builds on Android phone + unit tests run on Windows
Phase 1: Test Data & Rule Engine	3–5 days	Deliverable 1: Synthetic test dataset + deterministic engine	All ~35 LI-RADS® boundary cases pass offline
Phase 2: Robust UI	1–1.5 weeks	Deliverable 2: Tap-only input UI + 3 output tabs	Zero overflow errors; Alchemist goldens green
Phase 3: Background Process	4–6 days	Deliverable 3: Off-UI PDF/OCR + persistent WorkManager queue	Survives Airplane mode, app kill, and OEM sleep
Phase 4: Functional Testing App	5–7 days	Deliverable 4: Automated suite + installable QA-flavor APK	Patrol E2E passes; QA APK installs side-by-side
Phase 0: Lean Setup & Windows-Friendly Workflow
Standardize on Flutter 3.50.4 / Dart 3.14.4. To keep development snappy on an Intel Core i3-1115G4 / 8 GB RAM Windows 11 laptop, run pure Dart/widget tests locally on Windows and deploy directly over USB/ADB to a physical Android phone rather than running heavy emulators.

Core Dependencies (pubspec.yaml)
dependencies:
  sqflite: ^2.4.8                     # Local DB + FTS5 (native background thread)
  workmanager: ^0.10.10               # Persistent Android background queue
  pdf: any                            # A4 report builder (DavBfr dart_pdf)
  printing: ^5.14.3                   # Layout preview & native print dialog
  share_plus: any                     # WhatsApp / email PDF & log sharing
  google_mlkit_document_scanner: ^0.4.1  # Android/iOS only — guard with !kIsWeb
  google_mlkit_text_recognition: ^1.0.3  # Android minSdk 21, targetSdk 36

dev_dependencies:
  flutter_test:
    sdk: flutter
  sqflite_common_ffi: any             # Runs SQLite + FTS5 tests on Windows Dart VM
  alchemist: ^0.14.0                  # Golden UI tests
  patrol: ^4.12.0                     # E2E + native permission/dialog automation
Folder Structure
lib/domain/ — Pure Dart models & evaluateLiradsV2018 (zero Flutter imports).
lib/data/ — SQLite FTS5 repository, job_queue table, JSON fixture loader.
lib/services/ — PDF isolate renderer, OCR parser, optional Cloudflare Worker/FastAPI prose client.
lib/ui/ — Tap-only input cards, Couinaud segment selector, output tabs, timing checklist.
lib/qa/ — QA-only injector drawer, simulated failure toggles, debug log exporter (excluded from prod builds).
Phase 1 — Deliverable 1: Test Data & Verified Rule Engine
Build the synthetic test dataset before the UI so every screen is validated against realistic clinical edge cases. Never use real patient records.

Golden Rule Matrix (assets/test_data/lirads_v2018_cases.json): Target 30–35 labeled cases:
Eligibility gates (3): Under-18 / non-cirrhotic (Not Applicable), biopsy-proven (Not Applicable), treated lesion (Route to TRA placeholder).
Pre-table overrides (6): Missing arterial phase (LR-NC), definite tumor in vein on a tiny 6 mm lesion (LR-TIV), simple cyst (LR-1), probably benign (LR-2), rim APHE (LR-M), infiltrative/peripheral washout (LR-M).
Size & APHE table boundaries (12): 9.9 mm, 10.0 mm, 19.9 mm, and 20.0 mm. Pair the 10–19 mm Nonrim APHE + 1 feature edge cases: enhancing capsule alone → LR-4, nonperipheral washout alone → LR-5, threshold growth alone → LR-5.
Threshold growth math (6): +49.9% in 6.0 months (false), +50.0% in 6.0 months (true), +75% in 6.1 months (false), priorSizeMm = null (false), priorSizeMm = 0 (no divide-by-zero), manual growth toggle.
Ancillary & tie-break rules (6): LR-3 + favors malignancy → LR-4; LR-4 + favors malignancy → stays LR-4 (capped); conflicting → unchanged; tie-break at LR-1 (floors safely at LR-1).
Dirty OCR Text Fixtures (assets/test_data/ocr_samples.json): 10 messy snippets (e.g., "prev. lesion seg Vl 1.4 cm", misread l4 mm, missing dates, "approx 2.2cm") to harden regex extraction and prevent silent cm vs. mm conversion errors.
Performance Seed Script (tool/seed_300_cases.dart): Generates 300 synthetic case records to benchmark SQLite + FTS5 full-text search responsiveness and scrolling under clinic load.
Phase 2 — Deliverable 2: Robust Low-Tech UI
Design for fast, error-resistant tapping (target: under 45 seconds per case) with lightweight state (ValueNotifier / ChangeNotifier) persisted to SQLite on every meaningful change.

Input Flow (4 Progressive Cards)
Eligibility & Phase Gate: At-risk adult, untreated observation, diagnostic phases present.
Observation & Anatomy: Couinaud I–VIII chip grid, numeric size keypad with an explicit mm / cm toggle + confirmation chip, optional prior size/date picker.
Overrides & Phase Features: Mutually exclusive state locking — selecting LR-1 or LR-TIV dims incompatible APHE/washout chips with a one-line explanation.
Shorthand Note / Camera OCR Import: Free-text note passed only to the prose layer (never alters the deterministic category); OCR hidden behind !kIsWeb.
Output Layer (3 Tabs + Bonus Utility)
Structured Report Draft (deterministic template, 100% offline)
Plain-Language Patient Summary (optional AI rewrite, locked to the rule engine's category)
PDF Preview & One-Tap Share (printing + share_plus for WhatsApp/email)
Technologist Phase-Timing Checklist (Non-contrast, Late Arterial ~20–35 s, Portal Venous ~60–70 s, Delayed/Equilibrium ~3–5 min)
UI Hardening Checklist
Minimum 48 × 48 dp tap targets across every segment chip and toggle.
Respect MediaQuery safe areas and displayCornerRadii.
Verify layout with large TextScaler (1.3×–1.5×) and Light/Dark themes.
Debounced autosave + Undo/Reset toast to prevent accidental data loss.
Clear inline banners for offline mode, pending background jobs, and draft-review disclaimers.
Phase 3 — Deliverable 3: Background Process Architecture
Split background work by urgency so the UI never drops frames and jobs survive app restarts.

Task Type	Mechanism	Rationale
PDF rendering, FTS5 batch seeding, heavy regex parsing	Isolate.run / compute	Immediate off-main-thread work; keep SQLite writes on the main isolate where sqflite uses a native background thread
Optional AI prose / patient-summary queue	SQLite job_queue table + workmanager: ^0.10.10 one-off task (NetworkType.connected)	Survives app close & spotty Wi-Fi; retries with exponential backoff (pending → running → retrying → done / failed)
Multi-page OCR batch import	workmanager worker calling native ML Kit (Android/iOS only)	Keeps camera-import processing resilient
Cache cleanup & local draft pruning	workmanager periodic task (15 min Android floor)	Cleans stale temporary PDFs written by share_plus
OEM Battery-Optimization Safeguards (Oppo / Realme)
Opportunistic foreground flush: On every AppLifecycleState.resumed, check SQLite job_queue and immediately process overdue jobs.
In-app Tester Tip: Guide testers to Settings → Apps → [App] → Battery Usage → Allow background activity (plus Allow auto-launch and disabling Sleep standby optimization / Quick freeze on Realme UI).
Web Guards: Wrap workmanager, google_mlkit_*, and native paths behind !kIsWeb.
Phase 4 — Deliverable 4: Functional Testing App & Automated QA
A. Automated Test Suite
Unit & DB Tests (flutter_test + sqflite_common_ffi): Run all ~35 cases in lirads_v2018_cases.json, OCR unit conversions (1.4 cm → 14.0 mm), job_queue backoff states, and FTS5 latency across 300 seeded records.
Widget & Golden Tests (alchemist: ^0.14.0): Snapshot LR-5 summary card, locked LR-TIV overrides, 1.5× font scale, and Dark/Light themes.
E2E Native Tests (patrol: ^4.12.0 + patrol_cli): Drive the full flow (Segment VI → 24 mm → Nonrim APHE → Washout → Capsule → LR-5 → PDF), handle native Android permissions/share sheets, and test Airplane mode queue-and-retry.
B. Dedicated Installable QA App (--flavor qa)
Configure an Android product flavor with applicationIdSuffix ".qa" and app_name = "CT Assistant QA" so it installs side-by-side. Entrypoint lib/main_qa.dart adds an amber "QA BUILD — SYNTHETIC DATA ONLY" ribbon and a floating QA Drawer:

Scenario Injector: One-tap loader for all ~35 cases in lirads_v2018_cases.json.
Background Process Simulator: Enqueue Now, Simulate HTTP 503 Timeout, Force Resume Flush, and live job_queue inspector.
Bundled OCR Sample Picker: Runs synthetic prior-report images through ML Kit without paper sheets.
300-Case Load Button: One-tap seed/reset for SQLite FTS5 scroll and search checks.
Diagnostic Bundle Share: Exports active JSON input, LI-RADS rule trace, device/OS version, and last 50 logs via WhatsApp or email.
Compliance & Framing Notes
MVP Scope: Strictly de-identified (no patient name, phone, Aadhaar/ID, or UHID) and positioned as a structured documentation/templating draft tool requiring qualified radiologist verification.
India Regulatory Context:
DPDP Rules, 2025 (G.S.R. 846(E)): Main Data Fiduciary obligations take effect 13 May 2027 if identifiable patient personal data is ever stored in cloud/clinic systems.
CDSCO MDSW Guidance (CDSCO/MD/GD/MDSW/01/2026, 21 July 2026): Pure admin/templating/storage software falls outside Medical Devices Rules, 2017; automated diagnosis or clinical decision support triggers Class A–D MDSW licensing.
International: US identifiable PHI requires HIPAA/BAA-backed hosting with zero-data-retention terms.
