# AI Quiz Generator

A Flutter (Material 3) app that turns study material into multiple choice, short or long question quizzes, with PDF and Word export.

## Run it

1. Install [Flutter](https://docs.flutter.dev/get-started/install) (current stable) and Python 3.
2. Get a Gemini API key from [Google AI Studio](https://aistudio.google.com/apikey).
3. In this folder:

```bash
python setup.py          # creates android/ios/web, installs packages and icons
flutter run --dart-define=GEMINI_API_KEY=your_key
```

Android APK: `flutter build apk --release --dart-define=GEMINI_API_KEY=your_key`

Another model: add `--dart-define=GEMINI_MODEL=model-id` (default `gemini-3.8-flash`).

Tests: `flutter test`

## Accounts and saved history (optional)

Without this, everything works except sign in; history lasts until the app closes.

1. Create a project at [Firebase](https://console.firebase.google.com).
2. Enable **Authentication** (Email/Password and Anonymous) and **Firestore**.
3. Run:

```bash
dart pub global activate flutterfire_cli
flutterfire configure     # overwrites lib/firebase_options.dart
```

4. Paste `firestore.rules` into Firestore > Rules and publish.

## Before you publish the app

- **API key:** a key passed with `--dart-define` is compiled into the app and can be extracted. Fine for personal use or a class demo. For public release, move the Gemini call to your own server or use Firebase AI Logic with App Check.
- **Syncfusion:** `syncfusion_flutter_pdf` (reads PDF text) needs a free Community License or a paid one. Check the terms.
- **Privacy:** the text of the uploaded document is sent to Google's Gemini API.

## Layout

```
lib/
  main.dart, theme.dart, models.dart, validation.dart, app_state.dart
  screens/    home, create, generating, preview, history, account
  widgets/    shared parts, dialogs, edit and download sheets
  services/   text extraction, Gemini, PDF export, DOCX export
assets/       fonts and app icon
```

## Limits

- Scanned PDFs (pictures of pages) are not read: there is no OCR.
- PDF export covers Latin, Greek, Cyrillic and common symbols. Right-to-left and Asian scripts need an extra font and layout work.
- Fonts: Plus Jakarta Sans and Source Serif 4 (SIL Open Font License), DejaVu Sans (DejaVu Fonts License).
