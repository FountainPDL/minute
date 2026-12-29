#!/usr/bin/env bash
# CI only: generate a fresh native project from the pinned Flutter version,
# then apply MINUTE's name and icons. Native folders are never committed, so
# there are no stale Gradle/Xcode files to conflict with.
set -euo pipefail
p="$1"
flutter create --platforms="$p" --org com.fountainpdl --project-name minute .
rm -f test/widget_test.dart
cp -R "platform_assets/$p/." "$p/"

# Portable in-place edit (GNU and BSD sed differ).
edit() { perl -pi -e "$1" "$2"; }
case "$p" in
  android) edit 's/android:label="minute"/android:label="MINUTE"/' android/app/src/main/AndroidManifest.xml ;;
  ios)     edit 's/<string>Minute<\/string>/<string>MINUTE<\/string>/' ios/Runner/Info.plist ;;
  web)     edit 's/<title>minute<\/title>/<title>MINUTE<\/title>/' web/index.html
           edit 's/"(name|short_name)": "minute"/"$1": "MINUTE"/' web/manifest.json ;;
  windows) edit 's/L"minute"/L"MINUTE"/' windows/runner/main.cpp ;;
  linux)   edit 's/"minute"\)/"MINUTE")/' linux/runner/my_application.cc ;;
esac
flutter pub get
