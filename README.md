# Expense Tracker: offline, voice-first (Flutter, Android)

This is the "Expense Tracker.xlsx" sheet rebuilt as an Android app. Say *"I spent 40 rs on tea and 300 on a book and 210 on petrol"* and the app saves three separate rows. Everything stays on the phone in an on-device SQLite database. There is no account, backend or cloud.

| Sheet tab | In the app |
|---|---|
| **Expenses** (Date, Amount, Description, Category, Payment Method, Type) | **Expenses** tab: date-range chips (Today / This Week / This Month / This Year / All Time / Custom), plus filters for category, Need/Want and payment method. Search, tap to edit, swipe to delete (with undo) |
| **Dashboard** (week / month / year totals, highest category) | **Dashboard** tab: the same 4 scorecards, a monthly budget with what is left per day, a "This month so far" summary (skippable spending, biggest want, change from last month), a category donut, a Need vs Want donut and a monthly bar chart |
| Export | **Settings → Export to Excel**: builds an `.xlsx` with `Expenses` + `Dashboard` sheets and opens the Android share sheet |
| Your existing data | **Settings → Import from Excel**: pick your current `Expense Tracker.xlsx` and its rows are imported |

## Install it on your phone (no Android Studio needed)

Every push to GitHub builds an APK through GitHub Actions (`.github/workflows/build-apk.yml`).

1. Open the repo on GitHub, go to **Releases**, and open the newest **"Expense Tracker build N"**. You can also use **Actions → Build Android APK → latest run → Artifacts**.
2. On your Android phone, download `ExpenseTracker-buildN.apk` and open it.
3. Allow **"Install unknown apps"** for your browser or Files app when Android asks.
4. Open **Expense Tracker**. On the first mic tap, allow **Microphone**.

Builds are signed with the key in the repo secret `ANDROID_SIGNING_KEY` (GitHub → Settings → Secrets and variables → Actions), so a new build installs over the old one and keeps your data. Without the secret each build gets a throwaway key and Android refuses the update. Keep a private copy of the key: GitHub never shows it again, and it must never be committed.

## Run from source (USB debugging)

Requirements: Flutter 3.47+ and Android Studio (for the Android SDK).

```bash
flutter pub get
flutter test          # voice-parser and UI flow tests
```

On the phone, open Settings → About phone and tap **Build number** 7 times. Then go to Developer options and turn on **USB debugging**, and connect the phone over USB.

```bash
flutter devices       # your phone should be listed
flutter run           # debug build with hot reload
flutter build apk --release   # → build/app/outputs/flutter-apk/app-release.apk
```

## Lock-screen voice logging

1. Go to **Settings → Add "Log Expense" quick tile** (Android 13+ shows a one-tap system prompt). On older Android, swipe down twice, tap ✏️ Edit, and drag **Log Expense** into the active tiles.
2. With the phone locked, swipe down and tap **Log Expense**. A transparent overlay opens over the lock screen and starts listening. When you stop speaking it parses the sentence, saves the rows, vibrates twice, shows what it saved (with **Undo**) and closes itself after 4 seconds.
3. You can also long-press the app icon and choose **Log by voice**.

For **fully offline** speech, open the Google app → Settings → Voice → Offline speech recognition and download **English (India)**. Without that pack, Android's recogniser may need internet. The parsing itself is always offline.

## How the voice parser works

The parser is in `lib/features/voice/parser/expense_parser.dart`. It is pure Dart, rule-based, takes about 0 MB and runs in under a millisecond.

1. **Fix spelling:** "vegitables" → vegetables, "patrol" → petrol. Only words close to a known expense word change; real words and common names are left alone.
1. **Normalise:** `₹40`, `40rs`, `rs. 40`, `forty rupees`, `1,105`, `2k` all become plain numbers + `rs`.
2. **Split into clauses** on *and / also / then / plus / , ;*
3. **Stitch clauses** so each segment owns exactly one amount. For example, *"i also spent on the petrol"* + *"there i have spent 210 rs"* becomes Petrol ₹210.
4. **Classify** each segment:
   - **Description:** the meaningful words, with fillers removed ("Cab for parents from hotel to home").
   - **Category and Need/Want:** each known word carries both. Meals are Personal · Need, tea and snacks are Misc · Want, raw groceries are Housing · Need. The thing bought decides, not the place ("cab to hospital" is a cab). Say "it was a want/need" to override.
   - **Your corrections win:** change an expense's category or type in the app and that description is filed your way from then on. See or remove them in **Settings → Your corrections**.
   - **Payment:** cash / card / upi / gpay / phonepe / paytm, default **UPI**. A trailing "paid everything by cash" applies to all items.
   - **Date:** "yesterday" / "day before yesterday", default today.

Speaking saves immediately, and you can then Undo or tap a row to fix it. Listening continues through pauses: Android ends each recognition session after about a second of silence, so the app restarts it and joins the pieces. It only stops after 3.5 s of silence (6 s before the first word), or when you tap the mic.

Spoken amounts are normalised, so "five ten" → 510, "twelve fifty" → 1250, "five one zero" → 510, and amounts split by the engine ("5 10", "5:10") are joined back together. To add built-in words, edit `parser/expense_lexicon.dart` and run `dart run tool/generate_protected_words.dart`.

**Settings → Tidy up old Misc expenses** re-files earlier Misc rows with these rules. It shows the changes before saving.

## Project structure

```
lib/
  main.dart                         main() + quickVoiceMain() (lock-screen entrypoint)
  core/{theme,constants,utils,widgets}
  data/
    models/expense.dart             one sheet row
    db/app_database.dart            sqflite (expenses, learned categories, settings)
    repositories/expense_providers.dart   Riverpod state, filters, dashboard stats
  features/
    voice/  parser/, speech_controller.dart, voice_capture_sheet.dart, quick_voice_app.dart
    dashboard/  dashboard_screen.dart, widgets/charts.dart (fl_chart), widgets/budget.dart
    expenses/   expenses_screen.dart, expense_form_sheet.dart
    export/     excel_service.dart (export + import, `excel` package)
    settings/   settings_screen.dart
android/app/src/main/
  AndroidManifest.xml               RECORD_AUDIO, tile service, showWhenLocked activity
  kotlin/.../ExpenseTileService.kt  Quick Settings "Log Expense" tile
  kotlin/.../QuickVoiceActivity.kt  transparent overlay over the lock screen
  kotlin/.../MainActivity.kt        "add tile" prompt, voice-settings shortcut
```

Stack: Flutter · Riverpod · sqflite · speech_to_text · fl_chart · excel · share_plus · path_provider · file_picker.
