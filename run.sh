#!/usr/bin/env sh
# One command: sh run.sh   (pass a device id to pick one: sh run.sh -d <device>)
# Generates the android/ios folders on first run, gets packages, runs the
# tests, then launches the app on the connected emulator/simulator.
set -e

if [ ! -d android ] && [ ! -d ios ]; then
  flutter create --platforms=android,ios --project-name field_visits .
fi

flutter pub get
flutter test
flutter run "$@"
