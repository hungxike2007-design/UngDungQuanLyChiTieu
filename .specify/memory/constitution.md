# QuanLyChiTieu App Constitution

## Core Principles

### I. Offline-First & Atomic Financial Integrity (NON-NEGOTIABLE)

All monetary values MUST be stored and computed as exact 64-bit integers (`int`, in VND whole units); floating-point types (`double`) MUST NEVER be used to persist or accumulate balances or transaction amounts. Every create, update, or delete operation on `transactions` MUST execute inside a single Cloud Firestore `WriteBatch` using `FieldValue.increment()` computed via `TransactionDeltaCalculator`, updating `transactions`, `wallets.currentBalance`, and `monthly_summaries/{YYYY-MM}` atomically so offline persistence works reliably without requiring online-only `runTransaction`. Internal transfers (`type == 'transfer'`) MUST move funds between two distinct wallets without altering `totalIncome` or `totalExpense` in `monthly_summaries`. Wallets and categories referenced by historical transactions MUST be soft-archived (`isArchived: true`) instead of hard-deleted.

Rationale: Eliminates floating-point drift, guarantees sub-5-second offline recording, and keeps wallet balances and monthly reports reconciled across edits, cross-month moves, and deletions.

### II. Firebase Multi-Tenant Isolation & Read-Cost Discipline

All personal financial documents MUST reside strictly under `users/{uid}/...` and MUST be enforced server-side in `firestore.rules` with owner-only access (`request.auth.uid == userId`), positive integer amount validation, and self-transfer prevention (`toWalletId != walletId`). Dashboard, Budget, and Analytics screens MUST read aggregated totals from `monthly_summaries/{YYYY-MM}` rather than scanning raw transaction collections. Queries on `transactions` MUST use composite indexes declared in `firestore.indexes.json` and bounded limits, while low-cardinality collections (`wallets`, `categories`) MUST be shared through centralized Riverpod stream providers.

Rationale: Enforces strict data privacy between users and keeps typical daily reads well within Firebase Spark Plan limits.

### III. Feature-First Clean Architecture & Flutter SDK Discipline

Application code MUST follow the feature-first layout (`lib/app/`, `lib/core/`, `lib/features/<feature>/`), cleanly separating Firebase repositories and pure-Dart domain logic from UI presentation widgets. All Firestore document and collection references MUST be centralized in `lib/core/firebase/firestore_paths.dart`. UI files MUST import `package:material_ui/material_ui.dart` (targeting Flutter 3.47+ / Dart `^3.14.0`), use Material Rounded vector icons (`Icons.*_rounded` via `IconRegistry`) with zero emoji icons for structural UI, and use Riverpod 3 `NotifierProvider`, `StreamProvider`, and `Provider` APIs (no legacy `StateProvider`).

Rationale: Keeps features maintainable and prevents SDK breaking-change regressions such as `final class IconData` incompatibilities.

### IV. Accessible, Fast & Edge-to-Edge Mobile UX

Recording a new transaction MUST remain achievable in at most 3 taps / under 5 seconds via the centered `+` FAB and integrated calculator numpad (`CustomNumpad` + `MathEvaluator`). Every screen MUST support Light Mode and Dark Mode through semantic theme tokens (`AppColorsExtension` and `AppTheme`) without per-screen hardcoded colors, maintain at least 4.5:1 text contrast, and convey income/expense/transfer states using color plus explicit sign (`+`/`-`) and directional icons rather than color alone. All currency displays MUST apply `FontFeature.tabularFigures()` (`AmountText`) and honor Privacy Mode (`isBalanceHiddenProvider`). All bottom bars, numpads, and modal bottom sheets MUST respect bottom system insets (`SafeArea(top: false, maintainBottomViewPadding: true)`) to prevent overlap with Android 15 edge-to-edge and 3-button system navigation bars.

Rationale: Ensures effortless daily habit formation, accessible financial readability, public privacy, and reliable touch targets on modern Android and iOS devices.

### V. Testability & Verification Gates (NON-NEGOTIABLE)

Pure-Dart financial and formatting logic (`TransactionDeltaCalculator`, `MathEvaluator`, `CurrencyFormatter`, `DateRangeHelper`) MUST be covered by deterministic unit tests, including create, edit (amount, type, wallet, category, cross-month), transfer, and delete edge cases. Reusable interactive financial widgets (`AmountText`, `CustomNumpad`, and new shared inputs) MUST include widget tests verifying privacy masking and user interactions. Every code change MUST pass `flutter analyze` with zero issues and `flutter test` with 100% passing tests before merge or release.

Rationale: Financial calculation errors immediately destroy user trust; strict automated checks catch balance, parsing, and SDK regressions before deployment.

## Technical Stack & Security Constraints

- **Platform & SDK**: Flutter (`material_ui`), Dart `^3.14.0`, targeting Android, iOS, Web, and Windows.
- **Backend & Persistence**: Firebase project `quanlychitieu-app-2412` using `firebase_core`, `firebase_auth` (Email/Password + Anonymous with safe account linking), and `cloud_firestore` with offline persistence enabled (`CACHE_SIZE_UNLIMITED`).
- **Core Packages**: `flutter_riverpod` (v3), `go_router`, `fl_chart`, `google_fonts` (`IBM Plex Sans`), `intl` (`vi_VN`), `uuid`, `csv`, `share_plus`.
- **Storage & Media Constraints (Phase 2+)**: Receipt uploads to Firebase Storage MUST be scoped to `receipts/{uid}/**`, validated by `storage.rules` (`contentType.matches('image/.*')`, size `< 5MB`), and client-compressed prior to upload.
- **Sensitive Data Hygiene**: Credentials, signing keys, and secrets MUST NEVER be committed to version control; delete actions MUST provide a 5-second Undo flow in UI and remain reversible via `restoreTransaction`.

## Development Workflow & Quality Gates

- **Spec-Driven Delivery**: New features MUST progress through `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` → `/speckit-implement` (with `/speckit-clarify` and `/speckit-analyze` used whenever requirements or cross-file alignment are ambiguous).
- **Pre-Merge Gates**:
  1. `flutter analyze` reports 0 errors and 0 warnings.
  2. `flutter test` passes 100%, including new tests for any added domain logic or reusable widgets.
  3. Any schema or query change updates `firestore.rules` and `firestore.indexes.json` and is verified via `firebase deploy --only firestore` before release.
  4. UI changes are verified in both Light Mode and Dark Mode and checked for Android 15 edge-to-edge SafeArea compliance.

## Governance

This Constitution supersedes all ad-hoc development practices in `quanlychitieu_app`. Every feature specification, implementation plan, task breakdown, and pull request MUST verify compliance with the Core Principles and Quality Gates above; any intentional exception or added complexity MUST be explicitly justified in the feature's `plan.md`.

Amendments require updating `.specify/memory/constitution.md` with an explicit semantic version bump (`MAJOR` for breaking principle removals or redefinitions, `MINOR` for new principles or materially expanded governance, `PATCH` for clarifications and wording refinements), updating the `Last Amended` ISO date (`YYYY-MM-DD`), and reviewing the temporary Sync Impact Report before commit. Use `README.md` for runtime setup, architecture overview, and developer onboarding guidance.

**Version**: 1.0.0 | **Ratified**: 2026-12-30 | **Last Amended**: 2026-12-30
