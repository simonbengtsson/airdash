#!/bin/sh
# Prepares the Flutter project for an Xcode Cloud build. Called from
# ios/ci_scripts/ci_post_clone.sh and macos/ci_scripts/ci_post_clone.sh with
# the platform (ios or macos) as argument.
#
# Requires the APP_ENV_JSON secret environment variable in the Xcode Cloud
# workflow (the map from lib/env.dart, same as the GitHub Actions secret).
set -e

PLATFORM="$1"
cd "$CI_PRIMARY_REPOSITORY_PATH"

if [ -z "$APP_ENV_JSON" ]; then
  echo "APP_ENV_JSON environment variable is missing"
  exit 1
fi

# Same Flutter version as the GitHub Actions builds
FLUTTER_VERSION=$(sed -n 's/^ *FLUTTER_VERSION: *"\(.*\)"/\1/p' .github/workflows/build.yml)
if [ -z "$FLUTTER_VERSION" ]; then
  echo "Could not read FLUTTER_VERSION from .github/workflows/build.yml"
  exit 1
fi
if [ ! -d "$HOME/flutter" ]; then
  git clone https://github.com/flutter/flutter.git --depth 1 -b "$FLUTTER_VERSION" "$HOME/flutter"
fi
export PATH="$PATH:$HOME/flutter/bin"
flutter --version

# lib/env.dart is gitignored (same format as `dart run tools/scripts.dart app_env` writes)
printf '// Generated file. Do not edit.\nvar environment = <String, String>%s;\n' "$APP_ENV_JSON" > lib/env.dart

flutter precache "--$PLATFORM"
flutter pub get
# Writes version and build number from pubspec.yaml into the Xcode config,
# Xcode Cloud then archives and signs the app itself.
flutter build "$PLATFORM" --release --config-only
