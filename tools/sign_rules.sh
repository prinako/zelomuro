#!/usr/bin/env bash
set -euo pipefail

# Offline OpenSSL helper for generating ECDSA P-256 keys and signing/verifying
# Zelomuro rule JSON bundles matching RuleImportVerifier.buildCanonicalPayload.
# Keep generated private keys OUTSIDE the repository.

usage() {
  cat <<'EOF'
Usage:
  tools/sign_rules.sh keygen <private_key.pem> <public_key.spki.b64>
  tools/sign_rules.sh sign   <private_key.pem> <input_rules.json> <output_signed.json>
  tools/sign_rules.sh verify <public_key.spki.b64> <signed_rules.json>
EOF
  exit 1
}

build_canonical() {
  python3 - "$1" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding='utf-8'))
list_id = str(data['listId']).strip()
updated = str(data['updatedDate']).strip()
rules = sorted(
    (str(r['domain']).strip().lower().rstrip('.'), str(r['category']).strip())
    for r in data['rules']
)
joined = ';'.join(f'{d}:{c}' for d, c in rules)
sys.stdout.write(f'{list_id}|{updated}|{joined}')
PY
}

[[ $# -ge 1 ]] || usage
CMD="$1"
shift

case "$CMD" in
  keygen)
    [[ $# -eq 2 ]] || usage
    PRIV="$1"
    PUB_B64="$2"
    openssl ecparam -name prime256v1 -genkey -noout | openssl pkcs8 -topk8 -nocrypt -out "$PRIV"
    chmod 600 "$PRIV"
    openssl pkey -in "$PRIV" -pubout -outform DER | base64 -w 0 > "$PUB_B64"
    echo "Generated private key: $PRIV (keep offline, never commit)"
    echo "SPKI Base64 public key: $PUB_B64"
    ;;
  sign)
    [[ $# -eq 3 ]] || usage
    PRIV="$1"
    IN_JSON="$2"
    OUT_JSON="$3"
    TMP_CAN="$(mktemp)"
    TMP_SIG="$(mktemp)"
    trap 'rm -f "$TMP_CAN" "$TMP_SIG"' EXIT
    build_canonical "$IN_JSON" > "$TMP_CAN"
    openssl dgst -sha256 -sign "$PRIV" -out "$TMP_SIG" "$TMP_CAN"
    SIG_B64="$(base64 -w 0 < "$TMP_SIG")"
    python3 - "$IN_JSON" "$OUT_JSON" "$SIG_B64" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding='utf-8'))
data['signature'] = sys.argv[3]
with open(sys.argv[2], 'w', encoding='utf-8') as f:
    json.dump(data, f, indent=2)
    f.write('\n')
PY
    echo "Signed rule bundle written to: $OUT_JSON"
    ;;
  verify)
    [[ $# -eq 2 ]] || usage
    PUB_B64="$1"
    IN_JSON="$2"
    TMP_CAN="$(mktemp)"
    TMP_PUB="$(mktemp)"
    TMP_SIG="$(mktemp)"
    trap 'rm -f "$TMP_CAN" "$TMP_PUB" "$TMP_SIG"' EXIT
    build_canonical "$IN_JSON" > "$TMP_CAN"
    base64 -d < "$PUB_B64" > "$TMP_PUB"
    python3 - "$IN_JSON" <<'PY' | base64 -d > "$TMP_SIG"
import json, sys
data = json.load(open(sys.argv[1], encoding='utf-8'))
sys.stdout.write(data['signature'])
PY
    openssl dgst -sha256 -verify "$TMP_PUB" -keyform DER -signature "$TMP_SIG" "$TMP_CAN"
    ;;
  *)
    usage
    ;;
esac
