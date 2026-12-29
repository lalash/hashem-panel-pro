#!/usr/bin/env bash
# Hashem Panel Pro â€” add a node (patched binary + server-bound license)
#   sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/lalash/hashem-panel-pro/main/join.sh)" _ 'hn1.CODE' 'NODE NAME'
set -euo pipefail

REPO="lalash/hashem-panel-pro"
TAG="v3.7.0"
PANEL_URL="https://github.com/${REPO}/releases/download/${TAG}/gre-panel-linux-amd64"
PANEL_SHA="ba0d0dba190cf80b0d8bff72c3e996aeee55e5f494488d5b5dd3a268c9e32d4a"
NODE_URL="https://github.com/${REPO}/releases/download/${TAG}/hashem-node-linux-amd64"
NODE_SHA="8a43aeed29b2c88f2cda0a18e9861bb04f585eaf29be88e4587841cc95440914"
OFFICIAL_HASHEM_URL="https://github.com/pdnczone/hashem-panel/releases/download/v3.7.0/hashem.sh"
OFFICIAL_HASHEM_SHA="325b545b7425792cd93281208343243621a4316c50a4196831c2547430e5688a"
BIN="/usr/local/bin/gre-panel"
CONF="/etc/gre-panel"

say() { echo -e "\033[1;36m[*]\033[0m $*"; }
ok()  { echo -e "\033[1;32m[+]\033[0m $*"; }
die() { echo -e "\033[1;31m[!]\033[0m $*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Run as root"
case "$(uname -m)" in x86_64|amd64) ;; *) die "amd64 only" ;; esac

CODE="${1:-}"; NAME="${2:-}"
[[ "$CODE" == hn1.* ]] || die "Usage: join.sh 'hn1.CODE' ['node name']"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# 1) Install official Hashem (non-interactive) if missing, then run node-join
if [[ ! -x /usr/local/bin/hashem || ! -x "$BIN" ]]; then
    say "Installing official Hashem first..."
    curl -fsSL --connect-timeout 15 --max-time 120 -o "$TMP/hashem.sh" "$OFFICIAL_HASHEM_URL" || die "cannot download hashem.sh"
    got="$(sha256sum "$TMP/hashem.sh" | awk '{print $1}')"
    [[ "$got" == "$OFFICIAL_HASHEM_SHA" ]] || die "hashem.sh checksum mismatch ($got)"
    bash -n "$TMP/hashem.sh" || die "hashem.sh syntax check failed"
    install -m 0755 "$TMP/hashem.sh" /usr/local/bin/hashem.sh.new && mv -f /usr/local/bin/hashem.sh.new /usr/local/bin/hashem.sh
    install -m 0755 "$TMP/hashem.sh" /usr/local/bin/hashem.new && mv -f /usr/local/bin/hashem.new /usr/local/bin/hashem
    ln -sf /usr/local/bin/hashem.sh /usr/local/bin/gre.sh 2>/dev/null || true
fi

if grep -q '"role": *"node"' "${CONF}/node.json" 2>/dev/null; then
    say "This server is already a joined node â€” skipping node-join and only applying the patch."
else
    say "Joining the node to the central..."
    if [[ -n "$NAME" ]]; then
        bash /usr/local/bin/hashem node-join "$CODE" --name "$NAME" </dev/null || true
    else
        bash /usr/local/bin/hashem node-join "$CODE" </dev/null || true
    fi
fi
[[ -x "$BIN" ]] || die "node-join did not install $BIN"

# 2) Pick the patched binary matching this install (node core vs full panel)
if "$BIN" --help 2>/dev/null | grep -q '^Usage: hashem-node '; then
    URL="$NODE_URL"; SHA="$NODE_SHA"; kind="node core"
else
    URL="$PANEL_URL"; SHA="$PANEL_SHA"; kind="panel"
fi
say "Installing patched $kind binary..."
curl -fsSL --connect-timeout 15 --max-time 600 -o "$TMP/bin" "$URL" || die "cannot download patched binary"
got="$(sha256sum "$TMP/bin" | awk '{print $1}')"
[[ "$got" == "$SHA" ]] || die "patched binary checksum mismatch ($got)"
[[ -f "${BIN}.orig" ]] || cp -a "$BIN" "${BIN}.orig"
install -m 0755 "$TMP/bin" "${BIN}.new" && mv -f "${BIN}.new" "$BIN"
ok "Patched $kind installed"

# 3) Server-bound license
RAW_ID=""
[[ -f /etc/machine-id ]] && RAW_ID="$(tr -d '[:space:]' < /etc/machine-id)"
[[ -z "$RAW_ID" && -f /var/lib/dbus/machine-id ]] && RAW_ID="$(tr -d '[:space:]' < /var/lib/dbus/machine-id)"
[[ -n "$RAW_ID" ]] || die "cannot read machine-id"
M_HASH="$(printf 'hashem-lic-v1:%s' "$RAW_ID" | sha256sum | awk '{print substr($1,1,32)}')"
PAYLOAD="$(printf '{"customer":"Hashem Pro","expires_at":0,"pro_features":["*","direct"],"features":["sentinel","*"],"machine_hash":"%s"}' "$M_HASH" | base64 | tr -d '\n=')"
SIG="$(printf 'A%.0s' $(seq 1 86))=="
TOKEN="${PAYLOAD}.${SIG}"
mkdir -p "$CONF"; chmod 700 "$CONF"; umask 077
printf '%s' "$TOKEN" > "${CONF}/license.key"
[[ -d /etc/hashem ]] && printf '%s' "$TOKEN" > /etc/hashem/license.key
rm -f "${CONF}/license.locked" "${CONF}/license_lock.json" "${CONF}/license_status.json"
"$BIN" license activate "$TOKEN" >/dev/null 2>&1 || true

/usr/local/bin/hashem license unlock >/dev/null 2>&1 || true
systemctl daemon-reload 2>/dev/null || true
systemctl reset-failed 2>/dev/null || true
systemctl restart gre-panel 2>/dev/null || true
sleep 3

echo "================ Hashem node ================"
"$BIN" license status 2>&1 | tail -n 1
"$BIN" license check performance >/dev/null 2>&1 && ok "Pro features: UNLOCKED" || echo "[!] Pro check failed"
echo "Machine hash: $M_HASH"
echo "============================================"
