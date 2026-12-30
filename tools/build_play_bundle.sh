#!/usr/bin/env bash
set -euo pipefail

# Build and audit a Google Play Store Android App Bundle (AAB) for Zelomuro.
#
# Usage:
#   tools/build_play_bundle.sh [--dry-run] [extra flutter build flags...]
#
# Default mode enforces production signing (android/key.properties) and a
# non-placeholder ECDSA P-256 rule trust anchor (-PzelomuroRulePubKey=... or
# android/rule_trust_anchor.properties). Use --dry-run for local verification
# without production keys (never upload dry-run bundles to Google Play).

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DRY_RUN=false
EXTRA_ARGS=()
for arg in "$@"; do
  if [[ "$arg" == "--dry-run" ]]; then
    DRY_RUN=true
  else
    EXTRA_ARGS+=("$arg")
  fi
done

if [[ -n "${ZELOMURO_NO_FVM:-}" ]] || ! command -v fvm >/dev/null 2>&1; then
  DART_CMD=(dart)
  FLUTTER_CMD=(flutter)
else
  DART_CMD=(fvm dart)
  FLUTTER_CMD=(fvm flutter)
fi

GRADLE_ARGS=()
if [[ "$DRY_RUN" == false ]]; then
  if [[ ! -f "android/key.properties" ]]; then
    echo "ERROR: android/key.properties is missing. Configure your upload keystore outside the repo or pass --dry-run." >&2
    exit 1
  fi
  HAS_PUBKEY_PROP=false
  for arg in "${EXTRA_ARGS[@]}"; do
    if [[ "$arg" == -PzelomuroRulePubKey=* && "$arg" != "-PzelomuroRulePubKey=" ]]; then
      HAS_PUBKEY_PROP=true
    fi
  done
  if [[ "$HAS_PUBKEY_PROP" == false && ! -f "android/rule_trust_anchor.properties" ]]; then
    echo "ERROR: Offline rule trust anchor missing. Provide -PzelomuroRulePubKey=<SPKI_B64> or android/rule_trust_anchor.properties, or pass --dry-run." >&2
    exit 1
  fi
  GRADLE_ARGS+=("-PzelomuroRequireReleaseSigning=true")
else
  echo "NOTE: --dry-run enabled (do NOT upload this bundle to Google Play)."
fi

echo "==> 1/6 Formatting check"
"${DART_CMD[@]}" format --output=none --set-exit-if-changed lib test integration_test pigeons

echo "==> 2/6 Static analysis"
"${FLUTTER_CMD[@]}" analyze

echo "==> 3/6 Flutter unit & widget tests"
"${FLUTTER_CMD[@]}" test

echo "==> 4/6 Kotlin JVM unit tests"
(cd android && ./gradlew --quiet :app:testDebugUnitTest)

echo "==> 5/6 Build release AAB (R8 + Dart obfuscation + split debug info)"
rm -rf build/play_symbols
mkdir -p build/play_symbols
"${FLUTTER_CMD[@]}" build appbundle --release \
  --obfuscate \
  --split-debug-info=build/play_symbols \
  "${GRADLE_ARGS[@]}" \
  "${EXTRA_ARGS[@]}"

echo "==> 6/6 Forbidden runtime dependency audit"
TMP_DEPS="$(mktemp)"
trap 'rm -f "$TMP_DEPS"' EXIT
(cd android && ./gradlew --quiet :app:dependencies --configuration releaseRuntimeClasspath) > "$TMP_DEPS"
if grep -qiE "firebase|analytics|crashlytics|sentry|okhttp|retrofit|ktor|com\.google\.android\.gms|play-services|junit" "$TMP_DEPS"; then
  echo "ERROR: Forbidden runtime dependency detected in releaseRuntimeClasspath!" >&2
  grep -iE "firebase|analytics|crashlytics|sentry|okhttp|retrofit|ktor|com\.google\.android\.gms|play-services|junit" "$TMP_DEPS" >&2
  exit 1
fi

AAB_PATH="build/app/outputs/bundle/release/app-release.aab"
MAPPING_PATH="build/app/outputs/mapping/release/mapping.txt"

echo "AAB path:     $AAB_PATH"
echo "AAB size:     $(du -h "$AAB_PATH" | cut -f1)"
echo "AAB SHA-256:"
sha256sum "$AAB_PATH"
if [[ -f "$MAPPING_PATH" ]]; then
  echo "R8 mapping:   $MAPPING_PATH (upload to Play Console for crash deobfuscation)"
fi
echo "Dart symbols: build/play_symbols (keep locally; do not commit)"
echo "PLAY BUNDLE CHECKS PASSED."
