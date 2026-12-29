#!/usr/bin/env bash
# Hashem Panel Pro â€” hotfix for E-LIC-07 lock (ignores online license verdicts)
#   sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/lalash/hashem-panel-pro/main/fix-lock.sh)"
set -euo pipefail

REPO="lalash/hashem-panel-pro"
TAG="v3.7.0"
PATCHED_URL="https://github.com/${REPO}/releases/download/${TAG}/gre-panel-linux-amd64"
PATCHED_SHA="ba0d0dba190cf80b0d8bff72c3e996aeee55e5f494488d5b5dd3a268c9e32d4a"
BIN="/usr/local/bin/gre-panel"
CONF="/etc/gre-panel"

say() { echo -e "\033[1;36m[*]\033[0m $*"; }
ok()  { echo -e "\033[1;32m[+]\033[0m $*"; }
die() { echo -e "\033[1;31m[!]\033[0m $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root"
case "$(uname -m)" in x86_64|amd64) ;; *) die "amd64 only" ;; esac
[[ -x "$BIN" ]] || die "Hashem is not installed ($BIN missing)"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
say "Downloading patched gre-panel (hotfix)..."
curl -fsSL --connect-timeout 15 --max-time 600 -o "$TMP/gre-panel" "$PATCHED_URL" || die "download failed"
got="$(sha256sum "$TMP/gre-panel" | awk '{print $1}')"
[[ "$got" == "$PATCHED_SHA" ]] || die "checksum mismatch (got $got)"
[[ -f "${BIN}.orig" ]] || cp -a "$BIN" "${BIN}.orig"
install -m 0755 "$TMP/gre-panel" "${BIN}.new"
mv -f "${BIN}.new" "$BIN"
ok "Hotfix binary installed"

# Rebuild server-bound license key (same machine hash as the installer)
RAW_ID=""
[[ -f /etc/machine-id ]] && RAW_ID="$(tr -d '[:space:]' < /etc/machine-id)"
[[ -z "$RAW_ID" && -f /var/lib/dbus/machine-id ]] && RAW_ID="$(tr -d '[:space:]' < /var/lib/dbus/machine-id)"
[[ -n "$RAW_ID" ]] || die "cannot read machine-id"
M_HASH="$(printf 'hashem-lic-v1:%s' "$RAW_ID" | sha256sum | awk '{print substr($1,1,32)}')"
PAYLOAD="$(printf '{"customer":"Hashem Pro","expires_at":0,"pro_features":["*","direct"],"features":["sentinel","*"],"machine_hash":"%s"}' "$M_HASH" | base64 | tr -d '\n=')"
SIG="$(printf 'A%.0s' $(seq 1 86))=="
TOKEN="${PAYLOAD}.${SIG}"
mkdir -p "$CONF"; chmod 700 "$CONF"
umask 077
printf '%s' "$TOKEN" > "${CONF}/license.key"
[[ -d /etc/hashem ]] && printf '%s' "$TOKEN" > /etc/hashem/license.key
rm -f "${CONF}/license.locked" "${CONF}/license_lock.json" "${CONF}/license_status.json"
"$BIN" license activate "$TOKEN" >/dev/null 2>&1 || true

# Lift the lock drop-ins and restart
/usr/local/bin/hashem license unlock >/dev/null 2>&1 || true
systemctl daemon-reload 2>/dev/null || true
systemctl reset-failed 2>/dev/null || true
systemctl restart gre-panel 2>/dev/null || true
for u in /etc/systemd/system/hashem-*.service; do
    [[ -f "$u" ]] || continue
    systemctl reset-failed "$(basename "$u")" 2>/dev/null || true
    systemctl start "$(basename "$u")" 2>/dev/null || true
done
sleep 3

echo "================ Hashem Panel Pro ================"
"$BIN" license status 2>&1 | tail -n 1
"$BIN" license check performance >/dev/null 2>&1 && ok "Pro features: UNLOCKED" || echo "[!] Pro check failed"
"$BIN" free-tunnel status 2>/dev/null || true
echo "Machine hash: $M_HASH"
echo "=================================================="
