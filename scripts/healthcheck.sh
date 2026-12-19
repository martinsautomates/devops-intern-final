#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://localhost:8080}"

printf 'Checking application: %s\n' "$URL"

if ! HTTP_STATUS=$(curl -sS \
    --connect-timeout 5 \
    --max-time 10 \
    -o /dev/null \
    -w '%{http_code}' \
    -- "$URL"); then
    echo "ERROR: Unable to reach application." >&2
    exit 1
fi

if [ "$HTTP_STATUS" = "200" ]; then
    echo "SUCCESS: Application is healthy (HTTP 200)."
    exit 0
else
    printf 'ERROR: Expected HTTP 200, received HTTP %s.\n' \
        "$HTTP_STATUS" >&2
    exit 1
fi
