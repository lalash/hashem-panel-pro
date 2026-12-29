#!/usr/bin/env bash
# Hashem panel - license bypass patch (amd64)
# Run as root on the server where Hashem is (or will be) installed, AFTER the official installer.
#   bash patch-hashem.sh
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "Run as root (sudo)." >&2; exit 1; fi
case "$(uname -m)" in
    x86_64|amd64) ;;
    *) echo "This patched binary is for amd64 only (this machine: $(uname -m))." >&2; exit 1 ;;
esac

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCHED="$HERE/gre-panel-linux-amd64"
BIN="/usr/local/bin/gre-panel"
CONF="/etc/gre-panel"

[[ -f "$PATCHED" ]] || { echo "Patched binary not found next to this script: $PATCHED" >&2; exit 1; }
[[ -x "$BIN" ]] || { echo "Hashem is not installed yet ($BIN missing). Install it first, then run this script." >&2; exit 1; }

# 1) Keep a backup of the original binary, then install the patched one.
if [[ ! -f "${BIN}.orig" ]]; then
    cp -a "$BIN" "${BIN}.orig"
    echo "[+] Original binary backed up to ${BIN}.orig"
fi
install -m 0755 "$PATCHED" "${BIN}.new"
mv -f "${BIN}.new" "$BIN"
echo "[+] Patched gre-panel installed"

# 2) Build a license key bound to this server's machine-id.
RAW_ID=""
if [[ -f /etc/machine-id ]]; then
    RAW_ID="$(tr -d '[:space:]' < /etc/machine-id)"
elif [[ -f /var/lib/dbus/machine-id ]]; then
    RAW_ID="$(tr -d '[:space:]' < /var/lib/dbus/machine-id)"
fi
if [[ -z "$RAW_ID" ]]; then echo "Could not read /etc/machine-id" >&2; exit 1; fi

M_HASH="$(printf 'hashem-lic-v1:%s' "$RAW_ID" | sha256sum | awk '{print substr($1,1,32)}')"
PAYLOAD="$(printf '{"customer":"Hashem Pro","expires_at":0,"pro_features":["*","direct"],"features":["sentinel","*"],"machine_hash":"%s"}' "$M_HASH" | base64 | tr -d '\n=')"
SIG="$(printf 'A%.0s' $(seq 1 86))=="
TOKEN="${PAYLOAD}.${SIG}"

mkdir -p "$CONF"; chmod 700 "$CONF"
umask 077
printf '%s' "$TOKEN" > "${CONF}/license.key"
# extra locations the panel also reads
[[ -d /etc/hashem ]] && { mkdir -p /etc/hashem; printf '%s' "$TOKEN" > /etc/hashem/license.key; }
rm -f "${CONF}/license.locked"

# 3) Register the key through the patched binary (writes the same key file and validates it).
"$BIN" license activate "$TOKEN" >/dev/null 2>&1 || true

# 4) Restart the panel and show the result.
systemctl restart gre-panel 2>/dev/null || true
sleep 2
echo "================ Hashem license status ================"
"$BIN" license status 2>&1 | tail -n 1
"$BIN" license check performance >/dev/null 2>&1 && echo "Pro features: UNLOCKED" || echo "Pro features: check failed"
echo "Machine hash: $M_HASH"
echo "========================================================"
echo "Note: running 'hashem update' downloads the official binary again; re-run this script after an update."
