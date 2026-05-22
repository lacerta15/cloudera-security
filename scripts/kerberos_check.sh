#!/usr/bin/env bash
# Validate Kerberos principals and keytab health for Cloudera services
KEYTAB_DIR="${KEYTAB_DIR:-/etc/security/keytabs}"
REALM="${REALM:-EXAMPLE.COM}"

echo "=== Kerberos Health Check — $(date) ==="
echo "Realm: $REALM | Keytab dir: $KEYTAB_DIR"
echo ""

# KDC connectivity
echo "--- KDC Connectivity ---"
if kinit -k -t "${KEYTAB_DIR}/hdfs.keytab" "hdfs@${REALM}" 2>/dev/null; then
    echo "[OK]   KDC is reachable and hdfs keytab valid"
    kdestroy 2>/dev/null
else
    echo "[WARN] hdfs keytab auth failed — KDC may be down"
fi

# Check all keytabs
echo ""
echo "--- Keytab Validation ---"
find "$KEYTAB_DIR" -name "*.keytab" 2>/dev/null | while read kt; do
    PRINCIPAL=$(klist -k "$kt" 2>/dev/null | grep "@" | head -1 | awk '{print $2}')
    if [ -n "$PRINCIPAL" ]; then
        if kinit -k -t "$kt" "$PRINCIPAL" 2>/dev/null; then
            echo "[OK]   $(basename $kt) — $PRINCIPAL"
            kdestroy 2>/dev/null
        else
            echo "[FAIL] $(basename $kt) — $PRINCIPAL — AUTH FAILED"
        fi
    fi
done

# Ticket expiry check
echo ""
echo "--- Current Tickets ---"
klist 2>/dev/null || echo "(no active tickets)"

# Check Kerberos clock skew
echo ""
echo "--- Clock Skew Check ---"
TIMEDIFF=$(python3 -c "import ntplib,time; c=ntplib.NTPClient(); r=c.request('pool.ntp.org'); print(abs(r.offset))" 2>/dev/null || echo "N/A")
echo "NTP offset: ${TIMEDIFF}s (must be < 5 minutes for Kerberos)"
