#!/bin/bash
# =====================================================================
# JioFiber SIP B2BUA - Update .env via OTP Provisioner (Linux)
# =====================================================================
set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." &> /dev/null && pwd )"

echo "====================================================================="
echo "   JioFiber SIP B2BUA - Update .env via OTP Provisioner"
echo "====================================================================="
echo ""

# Detect systemd service WorkingDirectory and ExecStart if installed
SVC_WORKDIR=""
SVC_EXEC=""
SVC_EXISTS=0
if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files jiofiber-b2bua.service 2>/dev/null | grep -q "jiofiber-b2bua"; then
    SVC_EXISTS=1
    SVC_WORKDIR=$(systemctl show -p WorkingDirectory --value jiofiber-b2bua.service 2>/dev/null || true)
    SVC_EXEC=$(systemctl show -p ExecStart --value jiofiber-b2bua.service 2>/dev/null | sed -n 's/.*path=\([^ ;]*\).*/\1/p' || true)
fi

TARGET_DIR="${SVC_WORKDIR:-$SCRIPT_DIR}"
if [ ! -d "$TARGET_DIR" ]; then
    TARGET_DIR="$SCRIPT_DIR"
fi

B2BUA_BIN=""
for cand in "$SVC_EXEC" "$TARGET_DIR/b2bua" "$SCRIPT_DIR/b2bua" "$SCRIPT_DIR/bin/linux-amd64/b2bua" "/usr/local/bin/b2bua"; do
    if [ -n "$cand" ] && [ -x "$cand" ]; then
        B2BUA_BIN="$cand"
        break
    fi
done

if [ -z "$B2BUA_BIN" ]; then
    echo "[!] ERROR: b2bua binary not found."
    exit 1
fi

echo "[*] Target directory: $TARGET_DIR"
echo "[*] Executable:       $B2BUA_BIN"
echo ""

if [ "$SVC_EXISTS" -eq 1 ]; then
    echo "[*] Stopping jiofiber-b2bua.service..."
    sudo systemctl stop jiofiber-b2bua.service || true
fi

cd "$TARGET_DIR"
"$B2BUA_BIN" --provision

echo ""
echo "[x] .env updated in $TARGET_DIR/.env"

if [ "$SVC_EXISTS" -eq 1 ]; then
    echo "[*] Starting jiofiber-b2bua.service..."
    sudo systemctl start jiofiber-b2bua.service
    sudo systemctl status jiofiber-b2bua.service --no-pager -l | head -n 12
fi
