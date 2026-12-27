<div align="center">

<img src="assets/icon/app_icon.png" width="110" alt="AI Quiz Generator icon">

# AI Quiz Generator

**Turn your study material into a ready-to-print quiz in minutes.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-DD2C00?style=for-the-badge&logo=firebase&logoColor=white)
![Gemini](https://img.shields.io/badge/Google_Gemini-8E75B2?style=for-the-badge&logo=googlegemini&logoColor=white)

</div>

---

## ✨ Features

| | Feature | Details |
|---|---|---|
| 📄 | **Many file types** | PDF, PPTX, DOC, DOCX, TXT or pasted text |
| 🤖 | **AI questions** | Multiple choice, short and long questions |
| 🎯 | **Your choice** | 1 to 50 questions: Easy, Medium or Hard |
| ✏️ | **Full editing** | Add, edit, delete or regenerate questions |
| 📥 | **Export** | PDF or Word, with or without answers |
| 🔐 | **Accounts** | Email or guest sign-in with saved history |
| 🌙 | **Themes** | Light and dark mode |

## 🔄 How it works

```text
📤 Upload  ➜  ⚙️ Choose options  ➜  🤖 Generate  ➜  ✏️ Review  ➜  📥 Download
```

## 🚀 Getting started

**You need:** [Flutter](https://docs.flutter.dev/get-started/install) and a [Gemini API key](https://aistudio.google.com/apikey).

```bash
git clone https://github.com/yaqoobmsd2514/ai_quiz_generator.git
cd ai_quiz_generator
flutter create . --platforms="web,android"
flutter pub get
flutter run -d chrome --dart-define=GEMINI_API_KEY=your_key
```

> [!IMPORTANT]
> Replace `your_key` with your own key, and never save it in a project file.
> If `test/widget_test.dart` is created, delete it (it belongs to Flutter's sample app).

<details>
<summary><b>🔥 Firebase setup (optional, for sign-in and history)</b></summary>

<br>

1. Create a project in the [Firebase console](https://console.firebase.google.com).
2. Enable **Email/Password** and **Anonymous** sign-in.
3. Create a **Firestore** database and publish the rules in `firestore.rules`.
4. Run:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

</details>

## 📁 Project structure

```text
lib/
├── screens/     # Home, Create, Generating, Preview, History, Account
├── services/    # Text extraction, Gemini, PDF and Word export
├── widgets/     # Reusable UI parts
└── main.dart    # App entry point
assets/          # Fonts and app icon
design/          # Original UI design
test/            # Tests
```

## ⚠️ Good to know

- Scanned PDFs (pictures of pages) cannot be read.
- PDF export does not properly support Urdu, Arabic or Asian scripts.
- Document text is sent to the Google Gemini API.
- An API key built into a released app can be extracted.
- `syncfusion_flutter_pdf` requires a Syncfusion community or paid license.

## 👨‍💻 Author

**Muhammad Yaqoob**
[![GitHub](https://img.shields.io/badge/GitHub-yaqoobmsd2514-181717?logo=github)](https://github.com/yaqoobmsd2514)

---

<div align="center">

⭐ *If you like this project, give it a star!* ⭐

</div>
