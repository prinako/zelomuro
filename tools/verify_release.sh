#!/usr/bin/env bash
set -euo pipefail

# Reproducible release verification & privacy audit script for Zelomuro.
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ -n "${ZELOMURO_NO_FVM:-}" ]] || ! command -v fvm >/dev/null 2>&1; then
  DART_CMD=(dart)
  FLUTTER_CMD=(flutter)
else
  DART_CMD=(fvm dart)
  FLUTTER_CMD=(fvm flutter)
fi

echo "==> 1/7 Formatting check"
"${DART_CMD[@]}" format --output=none --set-exit-if-changed lib test integration_test pigeons

echo "==> 2/7 Static analysis"
"${FLUTTER_CMD[@]}" analyze

echo "==> 3/7 Flutter unit & widget tests"
"${FLUTTER_CMD[@]}" test

echo "==> 4/7 Kotlin JVM unit tests"
(cd android && ./gradlew --quiet :app:testDebugUnitTest)

echo "==> 5/7 Build release APK (R8 minified & shrunk)"
"${FLUTTER_CMD[@]}" build apk --release "$@"

APK_PATH="build/app/outputs/flutter-apk/app-release.apk"
AAPT2_BIN="$(find "${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}/build-tools" -name aapt2 2>/dev/null | sort -V | tail -n 1)"
if [[ -z "$AAPT2_BIN" ]]; then
  echo "ERROR: aapt2 not found under ANDROID_HOME/build-tools" >&2
  exit 1
fi

echo "==> 6/7 APK permission allowlist check"
ACTUAL_PERMS="$("$AAPT2_BIN" dump permissions "$APK_PATH" | sed -n "s/^uses-permission: name='\(.*\)'/\1/p" | sort -u)"
ALLOWED_PERMS="$(printf '%s\n' \
  'android.permission.ACCESS_NETWORK_STATE' \
  'android.permission.FOREGROUND_SERVICE' \
  'android.permission.FOREGROUND_SERVICE_SPECIAL_USE' \
  'android.permission.INTERNET' \
  'android.permission.POST_NOTIFICATIONS' \
  'online.prinako.zelomuro.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION' \
  | sort -u)"

echo "$ACTUAL_PERMS"
if [[ "$ACTUAL_PERMS" != "$ALLOWED_PERMS" ]]; then
  echo "ERROR: Release APK permissions differ from approved allowlist!" >&2
  diff -u <(echo "$ALLOWED_PERMS") <(echo "$ACTUAL_PERMS") || true
  exit 1
fi

echo "==> 7/7 Dependency & artifact checksum audit"
TMP_DEPS="$(mktemp)"
trap 'rm -f "$TMP_DEPS"' EXIT
(cd android && ./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath) > "$TMP_DEPS"
if grep -qiE "firebase|analytics|crashlytics|sentry|okhttp|retrofit|ktor|com\.google\.android\.gms|play-services|junit" "$TMP_DEPS"; then
  echo "ERROR: Forbidden runtime dependency detected in releaseRuntimeClasspath!" >&2
  grep -iE "firebase|analytics|crashlytics|sentry|okhttp|retrofit|ktor|com\.google\.android\.gms|play-services|junit" "$TMP_DEPS" >&2
  exit 1
fi

echo "Release APK size: $(du -h "$APK_PATH" | cut -f1)"
echo "Release APK SHA-256:"
sha256sum "$APK_PATH"
echo "ALL RELEASE CHECKS PASSED."
