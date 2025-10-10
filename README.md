# Budget Buddy

Smart personal finance tracker built with Flutter. Track income/expenses, view summaries, export your data (CSV/PDF) with date ranges, and get daily/weekly/monthly notifications — all in a clean, modern UI.

## Features

- Intuitive dashboard with categories and summaries
- Add, edit, and categorize transactions (income/expense)
- Export transactions
	- CSV or PDF
	- Filter by custom date range
	- Download to device (Android Downloads) or share
- Notifications (local)
	- Daily summary at a time you choose (defaults to 9:00 PM)
	- Weekly summary (every Sunday 9:00 PM)
	- Monthly summary (1st of month 9:00 PM)
- Light/Dark/System themes
- Optional SMS expense parsing (Android)
- Firebase-ready data layer (can work offline with local state)

## Screens

- Home: overview, balances, quick actions
- Add Expense/Income: create transactions fast
- Summary: weekly/monthly insights
- Categories: manage categories
- Settings: theme, exports, and notifications

## Tech Stack

- Flutter (Dart)
- State: Provider
- Storage/Backend: Firebase (Firestore/Auth) wiring available
- Notifications: flutter_local_notifications + timezone
- Export: csv, pdf, printing, share_plus, path_provider

## Project Structure

```
lib/
	main.dart
	models/
		transaction_model.dart
	providers/
		transaction_provider.dart
		category_provider.dart
		budget_provider.dart
		theme_provider.dart
	screens/
		home_screen.dart
		add_expense_screen.dart
		summary_screen.dart
		category_screen.dart
		settings_screen.dart
	services/
		transaction_repository.dart
		firestore_service.dart
		sms_expense_service.dart
		platform_sms.dart
	utils/
		notification_service.dart
		export_utils.dart
		constants.dart
		slide_route.dart
	widgets/
		export_dialog.dart
```

## Getting Started

Prerequisites:
- Flutter SDK installed
- Dart SDK (bundled with Flutter)
- Android Studio/Xcode for device emulators (or a real device)

Install dependencies:
```
flutter pub get
```

Run on a device/emulator:
```
flutter run
```

Build for release:
```
flutter build apk
# or
flutter build appbundle
```

### Firebase (Optional, already wired)

The repo includes `lib/firebase_options.dart` and Android `google-services.json`. If you want to connect your own Firebase project:
- Create a Firebase project
- Add Android/iOS/Web apps
- Download platform configs and replace existing ones
- Ensure `firebase_core` is initialized in `main.dart` (already done)

## Exports (CSV/PDF)

- Open Settings → Data Export → Export Transactions
- Pick a date range (optional)
- Choose CSV or PDF
- After generation, you can:
	- Download (Android: saved under `/storage/emulated/0/Download`)
	- Share directly via installed apps

Notes:
- On Android 10+, storage access is more restrictive. The app attempts to save to Downloads and falls back to share if saving fails.

## Notifications

Implemented via `flutter_local_notifications` with timezone-aware scheduling.

- Daily summary: configurable time (default 9:00 PM). Change in Settings → Notifications → Daily Expense Summary.
- Weekly summary: Sunday 9:00 PM.
- Monthly summary: 1st of every month 9:00 PM.

Android specifics:
- Android 12+ may require “Alarms & reminders” permission for exact scheduling.
- Ensure Notifications are enabled for the app.
- Some OEMs require disabling battery optimizations for timely alarms.

## Permissions

Android (declared in `android/app/src/main/AndroidManifest.xml`):
- POST_NOTIFICATIONS — show notifications
- SCHEDULE_EXACT_ALARM — precise scheduled notifications (Android 12+)
- READ/WRITE/MANAGE_EXTERNAL_STORAGE — to save exports (Downloads)
- READ_SMS — optional SMS parsing (Android restrictions apply on newer versions)

## Troubleshooting

- Notifications not firing at the set time:
	- Open app settings and enable Notifications
	- On Android 12+, enable “Alarms & reminders” for the app
	- Disable battery optimization for the app
	- Reopen app once after install so schedules can be restored

- Export “Download” doesn’t save:
	- On newer Androids, the OS can restrict direct writes; the app falls back to sharing
	- Check `/storage/emulated/0/Download` or use the Share option

- Date range dialog overflows on small screens:
	- The export dialog is responsive and scrollable; ensure system font scaling is not extreme

## Contributing

1. Fork the repo
2. Create a feature branch: `git checkout -b feat/awesome`
3. Commit your changes: `git commit -m "feat: add awesome"`
4. Push the branch: `git push origin feat/awesome`
5. Open a Pull Request

## License

This project is for personal/educational use. If you plan to publish it, ensure you comply with platform policies (Firebase configs, permissions, store guidelines).

