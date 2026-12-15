# Project Rulebase — Your Wallet (`chi_tieu`)

This file defines the coding standards, architecture boundaries, and workflow rules for this personal Flutter project.

## 1. Tech Stack & Environment

- **Framework:** Flutter (Dart SDK `^3.13.4`)
- **State Management:** `provider` (`ChangeNotifier`)
- **Routing:** `go_router` (`lib/app/app_router.dart`)
- **Backend & Services:** Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`, `firebase_ai`, `firebase_app_check`, `google_sign_in`)
- **Linting:** `package:flutter_lints/flutter.yaml` via `analysis_options.yaml`

## 2. Architecture & Directory Structure

Keep responsibilities separated across layers under `lib/`:

- `lib/app/` — App-level configuration and `GoRouter` setup (`app_router.dart`).
- `lib/models/` — Immutable/serializable data models (`user_model.dart`, `wallet_model.dart`, `transaction_model.dart`, `category_model.dart`, `budget_model.dart`, `notification_model.dart`).
- `lib/repositories/` — Firestore/data persistence layer extending `base_repository.dart`. All Firestore queries and writes belong here, not in UI screens.
- `lib/services/` — Business logic and platform/Firebase integrations (`auth_service.dart`, `default_data_service.dart`, `local_notification_service.dart`, `moment_image_service.dart`, `month_summary_logic.dart`, `phone_otp_service.dart`, `receipt_ocr_service.dart`, `theme_controller.dart`).
- `lib/providers/` — `ChangeNotifier` state holders consumed by the UI (`expense_provider.dart`, `transaction_provider.dart`, `wallet_provider.dart`, `category_provider.dart`, `budget_provider.dart`, `notification_provider.dart`, `user_provider.dart`).
- `lib/screens/` — Feature screens only; keep business logic and raw Firebase calls out of widgets.
- `lib/widgets/` — Reusable UI components (`app_bottom_nav.dart`, `app_button.dart`, `app_text_field.dart`, `finance_ui.dart`, `moment_image.dart`).
- `lib/theme/` — Theme definitions and color tokens (`app_colors.dart`, `app_theme.dart`, `your_wallet_themes.dart`).
- `lib/utils/` — Pure helpers/formatters (`currency_input_formatter.dart`).

## 3. Coding Conventions

- **No direct Firebase calls in screens:** Screens must call Providers or Services, which delegate persistence to Repositories.
- **Reuse theme & shared widgets:** Use `YourWalletThemes` (`light` / `dark`), `AppColors`, and shared widgets in `lib/widgets/` instead of duplicating button/input styles or hardcoding colors. Every UI change must work in both light and dark mode.
- **Navigation:** Use `go_router` routes defined in `lib/app/app_router.dart`; auth-gated redirects are managed by `AuthRouterNotifier`.
- **Null safety & error handling:** Handle async failures gracefully, avoid swallowing errors silently, and guard `context.mounted` before using `BuildContext` across `await` gaps.
- **Formatting & Lints:** Keep code clean under `flutter analyze` with zero new warnings or lint issues.

## 4. Firebase & Security Rules

- Keep `firestore.rules` and `storage.rules` strictly scoped to authenticated users (`request.auth != null` and user-owned `uid` paths).
- Never commit personal secrets, `.env` files, or private signing keys.

## 5. Verification & Testing

- Run `flutter analyze` after code changes.
- Run `flutter test` to verify existing tests pass before finishing a task.
- Add or update unit/widget tests in `test/` when changing models, formatters, or service logic (such as `month_summary_logic.dart`, `receipt_ocr_service.dart`, or `currency_input_formatter.dart`).
