#!/usr/bin/env bash
# Hashem Panel Pro â€” one-command installer (license bypass, amd64)
#   sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/lalash/hashem-panel-pro/main/install.sh)"
set -euo pipefail

REPO="lalash/hashem-panel-pro"
TAG="v3.7.0"
PATCHED_URL="https://github.com/${REPO}/releases/download/${TAG}/gre-panel-linux-amd64"
PATCHED_SHA="ba0d0dba190cf80b0d8bff72c3e996aeee55e5f494488d5b5dd3a268c9e32d4a"
OFFICIAL_HASHEM_URL="https://github.com/pdnczone/hashem-panel/releases/download/v3.7.0/hashem.sh"
OFFICIAL_HASHEM_SHA="325b545b7425792cd93281208343243621a4316c50a4196831c2547430e5688a"
BIN="/usr/local/bin/gre-panel"
CONF="/etc/gre-panel"

say()  { echo -e "\033[1;36m[*]\033[0m $*"; }
ok()   { echo -e "\033[1;32m[+]\033[0m $*"; }
die()  { echo -e "\033[1;31m[!]\033[0m $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root:  sudo bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/${REPO}/main/install.sh)\""
case "$(uname -m)" in
    x86_64|amd64) ;;
    *) die "This patched build is for amd64 only (this machine: $(uname -m))." ;;
esac
command -v curl >/dev/null 2>&1 || { apt-get update -y >/dev/null 2>&1; apt-get install -y curl >/dev/null 2>&1 || true; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# ---------------------------------------------------------------------------
# 1) Install the official Hashem panel first if it is not installed yet
# ---------------------------------------------------------------------------
if [[ ! -x "$BIN" || ! -x /usr/local/bin/hashem ]]; then
    say "Hashem is not installed yet â€” installing the official panel (non-interactive)..."
    curl -fsSL --connect-timeout 15 --max-time 120 -o "$TMP/hashem.sh" "$OFFICIAL_HASHEM_URL" \
        || curl -fsSL --connect-timeout 15 --max-time 120 -o "$TMP/hashem.sh" "https://raw.githubusercontent.com/pdnczone/hashem-panel/v3.7.0/hashem.sh" \
        || die "Could not download hashem.sh"
    got="$(sha256sum "$TMP/hashem.sh" | awk '{print $1}')"
    [[ "$got" == "$OFFICIAL_HASHEM_SHA" ]] || die "hashem.sh checksum mismatch ($got)"
    bash -n "$TMP/hashem.sh" || die "hashem.sh syntax check failed"
    install -m 0755 "$TMP/hashem.sh" /usr/local/bin/hashem.sh.new
    mv -f /usr/local/bin/hashem.sh.new /usr/local/bin/hashem.sh
    install -m 0755 "$TMP/hashem.sh" /usr/local/bin/hashem.new
    mv -f /usr/local/bin/hashem.new /usr/local/bin/hashem
    ln -sf /usr/local/bin/hashem.sh /usr/local/bin/gre.sh 2>/dev/null || true
    # no TTY on stdin -> hashem runs its automatic installer and exits
    bash /usr/local/bin/hashem </dev/null || true
    ok "Official panel installed"
fi
[[ -x "$BIN" ]] || die "Official installer did not produce $BIN â€” check /var/log/hashem/install.log"

# ---------------------------------------------------------------------------
# 2) Download and install the patched gre-panel binary
# ---------------------------------------------------------------------------
say "Downloading patched gre-panel ${TAG}..."
curl -fsSL --connect-timeout 15 --max-time 600 -o "$TMP/gre-panel" "$PATCHED_URL" \
    || die "Could not download patched binary from $PATCHED_URL"
got="$(sha256sum "$TMP/gre-panel" | awk '{print $1}')"
[[ "$got" == "$PATCHED_SHA" ]] || die "Patched binary checksum mismatch (got $got)"
if [[ ! -f "${BIN}.orig" ]]; then
    cp -a "$BIN" "${BIN}.orig"
    ok "Original binary backed up to ${BIN}.orig"
fi
install -m 0755 "$TMP/gre-panel" "${BIN}.new"
mv -f "${BIN}.new" "$BIN"
ok "Patched gre-panel installed"

# ---------------------------------------------------------------------------
# 3) Build a server-bound license key (valid until 2100)
# ---------------------------------------------------------------------------
RAW_ID=""
if [[ -f /etc/machine-id ]]; then
    RAW_ID="$(tr -d '[:space:]' < /etc/machine-id)"
elif [[ -f /var/lib/dbus/machine-id ]]; then
    RAW_ID="$(tr -d '[:space:]' < /var/lib/dbus/machine-id)"
fi
[[ -n "$RAW_ID" ]] || die "Could not read /etc/machine-id"

M_HASH="$(printf 'hashem-lic-v1:%s' "$RAW_ID" | sha256sum | awk '{print substr($1,1,32)}')"
PAYLOAD="$(printf '{"customer":"Hashem Pro","expires_at":0,"pro_features":["*","direct"],"features":["sentinel","*"],"machine_hash":"%s"}' "$M_HASH" | base64 | tr -d '\n=')"
SIG="$(printf 'A%.0s' $(seq 1 86))=="
TOKEN="${PAYLOAD}.${SIG}"

mkdir -p "$CONF"; chmod 700 "$CONF"
umask 077
printf '%s' "$TOKEN" > "${CONF}/license.key"
if [[ -d /etc/hashem ]]; then printf '%s' "$TOKEN" > /etc/hashem/license.key; fi
rm -f "${CONF}/license.locked"

"$BIN" license activate "$TOKEN" >/dev/null 2>&1 || true
ok "License key generated for machine hash ${M_HASH}"

# ---------------------------------------------------------------------------
# 4) Restart the panel and print the result
# ---------------------------------------------------------------------------
/usr/local/bin/hashem license unlock >/dev/null 2>&1 || true
systemctl daemon-reload 2>/dev/null || true
systemctl reset-failed 2>/dev/null || true
systemctl enable gre-panel 2>/dev/null || true
systemctl restart gre-panel 2>/dev/null || true
for u in /etc/systemd/system/hashem-*.service; do
    [[ -f "$u" ]] || continue
    systemctl reset-failed "$(basename "$u")" 2>/dev/null || true
    systemctl start "$(basename "$u")" 2>/dev/null || true
done
sleep 3

echo
echo "================ Hashem Panel Pro ================"
"$BIN" license status 2>&1 | tail -n 1
"$BIN" license check performance >/dev/null 2>&1 && ok "Pro features: UNLOCKED (all features)" || echo "[!] Pro check failed"
echo "=================================================="
echo
/usr/local/bin/hashem show-panel-url 2>/dev/null || true
echo
echo "Run 'hashem' anytime for the management menu."
echo "Note: 'hashem update' replaces the binary with the official one â€” just re-run this installer afterwards."
