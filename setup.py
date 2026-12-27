#!/usr/bin/env python3
"""Creates the android/ios/web folders and applies the settings this app needs.

Usage (from the project folder):  python setup.py   (or python3 setup.py)
"""
import pathlib
import re
import shutil
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent
flutter = shutil.which("flutter")
if not flutter:
    sys.exit("Flutter was not found. Install it from https://flutter.dev and reopen the terminal.")


def run(*args):
    print(">", "flutter", *args)
    subprocess.run([flutter, *args], cwd=root, check=True)


run("create", ".", "--project-name", "ai_quiz_generator", "--platforms", "android,ios,web")
# `flutter create` adds a counter-app test that does not match this project.
(root / "test" / "widget_test.dart").unlink(missing_ok=True)

manifest = root / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
text = manifest.read_text(encoding="utf-8")
if "android.permission.INTERNET" not in text:
    # Debug builds have internet access already; release builds need this line.
    text = text.replace(
        "<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
text = re.sub(r'android:label="[^"]*"', 'android:label="AI Quiz Generator"', text, count=1)
manifest.write_text(text, encoding="utf-8")

run("pub", "get")
dart = shutil.which("dart") or str(pathlib.Path(flutter).with_name("dart"))
subprocess.run([dart, "run", "flutter_launcher_icons"], cwd=root, check=True)
print("\nDone. Now run:  flutter run --dart-define=GEMINI_API_KEY=your_key")
