#!/usr/bin/env bash
# Check TLS certificate expiry for Cloudera services
WARN_DAYS="${WARN_DAYS:-30}"
declare -A SERVICES=(
    ["Cloudera Manager"]="7183"
    ["HDFS NameNode"]="50470"
    ["HBase Master"]="16010"
    ["Hue"]="8889"
    ["Knox"]="8443"
)
CM_HOST="${CM_HOST:-localhost}"
echo "=== TLS Certificate Expiry Check (warn if < ${WARN_DAYS} days) ==="
for svc in "${!SERVICES[@]}"; do
    port="${SERVICES[$svc]}"
    EXPIRY=$(echo | openssl s_client -connect "${CM_HOST}:${port}" -servername "$CM_HOST" 2>/dev/null |              openssl x509 -noout -enddate 2>/dev/null | cut -d= -f2)
    if [ -n "$EXPIRY" ]; then
        EXP_EPOCH=$(date -d "$EXPIRY" +%s 2>/dev/null || gdate -d "$EXPIRY" +%s 2>/dev/null)
        NOW_EPOCH=$(date +%s)
        DAYS_LEFT=$(( (EXP_EPOCH - NOW_EPOCH) / 86400 ))
        ICON="✅"; [ "$DAYS_LEFT" -lt "$WARN_DAYS" ] && ICON="⚠️ "
        echo "  ${ICON}  ${svc:-?} :${port} — expires: ${EXPIRY} (${DAYS_LEFT} days)"
    else
        echo "  ❓  ${svc:-?} :${port} — TLS not available or port closed"
    fi
done
