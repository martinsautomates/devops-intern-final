# DevOps Intern Final Assessment

## Author

Efunnuga Martins Oreofeoluwa

## Project Overview

An end-to-end DevOps deployment pipeline for a
containerised NGINX web application.

This project covers source control, Linux scripting,
containerisation, continuous integration, container
registry publishing, Nomad orchestration, Consul
service discovery and Grafana Loki log aggregation.

## Project Status

Development in progress.

## Reference Application

- Source: https://github.com/FanoyG/containerized-web-app-docker-kubernetes
- Upstream author: FanoyG
- Upstream commit: 876201ba3349f93ed8f7786c8c81a6b7769dc583
- Licence: MIT

The original application is vendored into this repository
and will be adapted to meet the DevOps final assessment
requirements. The original licence is retained in LICENSE.

## Task 2 - Linux Scripting

### Objective

Implement two executable Bash scripts for reporting
host system information and validating application
availability through HTTP health checks.

### System Information Script

Location: `scripts/sysinfo.sh`

The script reports the current user, effective UID,
hostname, kernel release, ISO-8601 system date,
disk usage, memory usage and Docker daemon status.

Run:

    ./scripts/sysinfo.sh

Observed output on 2026-12-19 (abridged):

    ===== SYSTEM INFORMATION =====
    Current user: martins
    Effective UID: 1000
    Hostname: DESKTOP-GPOV3K7
    Kernel release: 6.6.87.2-microsoft-standard-WSL2
    System date: 2026-12-19T17:03:08Z

    ===== DISK USAGE =====
    /dev/sdd  1007G  2.6G  954G  1%  /
    C:\       238G   196G  43G   83% /mnt/c

    ===== MEMORY USAGE =====
                   total   used    free    available
    Mem:           7.7Gi   599Mi   6.5Gi   7.1Gi
    Swap:          2.0Gi   0B      2.0Gi

    ===== DOCKER DAEMON STATUS =====
    Docker daemon: Running and accessible

The WSL virtual filesystem capacity is different
from the physical storage available on the Windows host.

### Application Health Check Script

Location: `scripts/healthcheck.sh`

The script accepts an optional URL argument and defaults
to http://localhost:8080 when no argument is supplied.

It returns exit code 0 only when the HTTP response is 200.
Connection failures and unexpected HTTP responses return
exit code 1 with diagnostic messages.

A temporary Python HTTP server was used to validate
the script independently before NGINX container deployment.

Test server setup:

    TEST_DIR=$(mktemp -d)
    echo "Health check test" > "$TEST_DIR/index.html"
    python3 -m http.server 8080 --bind 127.0.0.1 \
      --directory "$TEST_DIR" > /tmp/devops-healthcheck-test.log 2>&1 &
    TEST_PID=$!
    sleep 2

Observed test results:

| Test | HTTP response | Exit code | Result |
|------|---------------|-----------|--------|
| Default URL | 200 | 0 | PASS |
| Custom URL | 200 | 0 | PASS |
| Missing page | 404 | 1 | PASS |
| Connection failure | Unreachable | 1 | PASS |

Test commands:

    ./scripts/healthcheck.sh
    echo $?

    ./scripts/healthcheck.sh http://127.0.0.1:8080
    echo $?

    ./scripts/healthcheck.sh http://127.0.0.1:8080/missing-page
    echo $?

    ./scripts/healthcheck.sh http://127.0.0.1:65534
    echo $?

Observed successful output:

    Checking application: http://localhost:8080
    SUCCESS: Application is healthy (HTTP 200).
    Exit code: 0

Observed HTTP failure output:

    Checking application: http://127.0.0.1:8080/missing-page
    ERROR: Expected HTTP 200, received HTTP 404.
    Exit code: 1

Observed connection failure output:

    ERROR: Unable to reach application.
    Exit code: 1

Temporary test server cleanup:

    kill "$TEST_PID"
    rm -r -- "$TEST_DIR"

### ShellCheck Validation

ShellCheck version: 0.9.0

    shellcheck scripts/*.sh
    echo "ShellCheck exit code: $?"

Observed output:

    ShellCheck exit code: 0

Both scripts passed ShellCheck without diagnostics.

### Executable File Permissions

    chmod +x scripts/sysinfo.sh scripts/healthcheck.sh
    git add scripts/sysinfo.sh scripts/healthcheck.sh
    git update-index --chmod=+x scripts/sysinfo.sh
    git update-index --chmod=+x scripts/healthcheck.sh
    git ls-files --stage scripts/

Observed Git file modes:

    100755 scripts/healthcheck.sh
    100755 scripts/sysinfo.sh

Both scripts have executable permissions tracked in Git.

### Shell Compatibility

Both scripts explicitly use Bash and enable
`set -euo pipefail` as required by the assessment.
The script logic uses portable shell constructs where
practical, with Linux-specific utilities for host reporting.
