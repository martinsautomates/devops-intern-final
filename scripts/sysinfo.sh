#!/usr/bin/env bash
set -euo pipefail

echo "===== SYSTEM INFORMATION ====="

printf 'Current user: %s\n' "$(id -un)"
printf 'Effective UID: %s\n' "$(id -u)"
printf 'Hostname: %s\n' "$(hostname)"
printf 'Kernel release: %s\n' "$(uname -r)"
printf 'System date: %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')"

echo
echo "===== DISK USAGE ====="
df -h

echo
echo "===== MEMORY USAGE ====="
free -h

echo
echo "===== DOCKER DAEMON STATUS ====="

if command -v docker >/dev/null 2>&1; then
    if docker info >/dev/null 2>&1; then
        echo "Docker daemon: Running and accessible"
    else
        echo "Docker daemon: Unavailable or inaccessible"
    fi
else
    echo "Docker: Not installed"
fi
