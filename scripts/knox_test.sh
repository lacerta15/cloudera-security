#!/usr/bin/env bash
# Test Knox Gateway topology endpoints
KNOX_HOST="${KNOX_HOST:-localhost}"
KNOX_PORT="${KNOX_PORT:-8443}"
KNOX_USER="${KNOX_USER:-admin}"
KNOX_PASS="${KNOX_PASS:-admin}"
TOPOLOGIES=("${@:-cdp-proxy default}")
echo "=== Knox Gateway Test — ${KNOX_HOST}:${KNOX_PORT} ==="
for topology in "${TOPOLOGIES[@]}"; do
    echo "--- Topology: $topology ---"
    code=$(curl -sk -o /dev/null -w "%{http_code}"         -u "${KNOX_USER}:${KNOX_PASS}"         "https://${KNOX_HOST}:${KNOX_PORT}/gateway/${topology}/webhdfs/v1/?op=LISTSTATUS")
    if [ "$code" = "200" ]; then
        echo "  ✅ WEBHDFS: OK (HTTP $code)"
    else
        echo "  ❌ WEBHDFS: FAILED (HTTP $code)"
    fi
    # Test YARN RM proxy
    code=$(curl -sk -o /dev/null -w "%{http_code}"         -u "${KNOX_USER}:${KNOX_PASS}"         "https://${KNOX_HOST}:${KNOX_PORT}/gateway/${topology}/resourcemanager/v1/cluster")
    echo "  $([ "$code" = "200" ] && echo ✅ || echo ❌) YARN RM: HTTP $code"
done
