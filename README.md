[![CI](https://github.com/martinsautomates/devops-intern-final/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/martinsautomates/devops-intern-final/actions/workflows/ci.yml)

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

## Task 3 - Containerisation

### Objective

Package the reference NGINX web application into
a lightweight container with a non-root runtime,
custom configuration, health endpoint and
build-time source revision identifier.

### Container Configuration

| Parameter | Value |
|-----------|-------|
| Base image | nginx:1.30.9-alpine-slim |
| Application port | 8080 |
| Runtime UID | 101 |
| Runtime GID | 101 |
| Health endpoint | /healthz |
| Build argument | BUILD_SHA |
| Health check interval | 10 seconds |
| Health check timeout | 3 seconds |
| Health check retries | 3 |

The NGINX configuration uses writable temporary
directories and a PID file under /tmp to support
execution as an unprivileged user.

Access logs are written to standard output and
error logs to standard error to support subsequent
log aggregation using Promtail and Grafana Loki.

### Dockerfile Validation

    docker run --rm -i hadolint/hadolint:v2.12.0 \
      hadolint - < app/Dockerfile

    echo "Hadolint exit code: $?"

Observed output:

    Hadolint exit code: 0

### Build the Container Image

    BUILD_SHA=$(git rev-parse HEAD)

    docker build \
      --build-arg BUILD_SHA="$BUILD_SHA" \
      -t devops-nginx:"$BUILD_SHA" \
      ./app

The Dockerfile replaces the __BUILD_SHA__
placeholder in index.html with the supplied
Git commit identifier during image build.

The same identifier is recorded in the OCI
image revision label.

The initial local development build used:

    2c9ed6b65853b8a74784c0be3294ed83b7dda89b

This build included local development changes.
The CI pipeline will build from committed source
and inject the corresponding GitHub commit SHA.

### Image Size Verification

    docker images devops-nginx

    docker image inspect devops-nginx:"$BUILD_SHA" \
      --format 'Image size in bytes: {{.Size}}'

Observed results:

| Measurement | Result |
|-------------|--------|
| Image ID | d39501e5114f |
| Disk usage | 29.3 MB |
| Content size | 8.25 MB |
| Image size in bytes | 29284413 |
| Assessment limit | 60 MB |
| Result | PASS |

The final local image is approximately 51.2%
below the assessment's maximum image size.

### Run the Container

    docker run -d \
      --name devops-nginx \
      -p 127.0.0.1:8080:8080 \
      devops-nginx:"$BUILD_SHA"

    docker ps --filter name=devops-nginx

Observed container status:

    Up 22 minutes (healthy)

Observed port mapping:

    127.0.0.1:8080->8080/tcp

### Application Response

    curl -sS -D - -o /dev/null http://localhost:8080/

Observed response (selected headers):

    HTTP/1.1 200 OK
    Server: nginx
    Content-Type: text/html
    Content-Length: 36315

### Health Endpoint Verification

    curl -i http://localhost:8080/healthz

Observed response (selected headers and body):

    HTTP/1.1 200 OK
    Server: nginx
    Content-Type: text/plain
    Content-Length: 3

    OK

### Build Identifier Verification

    curl -fsS http://localhost:8080/ | grep -F "$BUILD_SHA"

Observed output:

    <p>Build SHA: <code>2c9ed6b65853b8a74784c0be3294ed83b7dda89b</code></p>

The build identifier is successfully injected
into the application page during image creation.

### Non-Root Runtime Verification

    docker exec devops-nginx id

Observed output:

    uid=101(nginx) gid=101(nginx) groups=101(nginx)

The container runs as the unprivileged nginx
user rather than the root user.

### NGINX Configuration Validation

    docker exec devops-nginx nginx -t

Observed output:

    nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
    nginx: configuration file /etc/nginx/nginx.conf test is successful

### Health Check Script Integration

    ./scripts/healthcheck.sh http://localhost:8080/healthz

    echo "Exit code: $?"

Observed output:

    Checking application: http://localhost:8080/healthz
    SUCCESS: Application is healthy (HTTP 200).
    Exit code: 0

### Docker Container Health

    docker inspect --format '{{.State.Health.Status}}' devops-nginx

Observed output:

    healthy

### Result

The NGINX application was successfully containerised
using a pinned base image, non-root runtime,
custom port, health endpoint and build identifier.

All recorded container validation tests passed.
The image is below the required 60 MB limit.

## Task 4 - Continuous Integration

### Objective

Automate source validation, container image building,
application testing and registry publishing through
GitHub Actions.

Workflow location: `.github/workflows/ci.yml`

### Pipeline Stages

| Job | Responsibility | Dependency |
|-----|----------------|------------|
| lint | ShellCheck and Hadolint validation | None |
| build | Build image and verify image size | lint |
| test | Run container and validate application | build |
| publish | Publish tested image to GHCR | test |

The workflow runs on pushes and pull requests
targeting the main branch.

The build job exports the Docker image as a workflow
artifact. The test and publish jobs download and load
that same artifact, ensuring that the published image
is the image that passed the automated tests.

The test job verifies container readiness, HTTP 200
responses, the injected Git commit identifier and
non-root execution.

Publishing is restricted to successful pushes
to main.

### Registry

Container image:

    ghcr.io/martinsautomates/devops-intern-final

Published tags:

- Git commit SHA
- latest

Authentication uses the temporary GITHUB_TOKEN.
The workflow grants package write permission only
to the publishing job. No long-lived credentials
are stored in the repository.

### CI Execution Results

### Pull Request CI Results

Pull request: #1

The initial workflow passed but reported Node.js 20
deprecation warnings from the artifact actions.

The artifact actions were updated to:

- actions/upload-artifact@v6
- actions/download-artifact@v7

The updated pull request workflow completed
successfully in 57 seconds.

| Job | Status | Duration |
|-----|--------|----------|
| lint | Success | 14s |
| build | Success | 16s |
| test | Success | 18s |
| publish | Skipped | 0s |

Publishing was correctly skipped because the
workflow was triggered by a pull request.

### Main Branch CI Results

The pull request was self-reviewed and merged
into main using a merge commit, preserving the
incremental development history.

The main branch workflow completed successfully
in 1 minute and 5 seconds.

| Job | Status | Duration |
|-----|--------|----------|
| lint | Success | 14s |
| build | Success | 11s |
| test | Success | 12s |
| publish | Success | 17s |

The workflow generated a 7.81 MB image artifact.

Main branch workflow:
https://github.com/martinsautomates/devops-intern-final/actions/runs/50525046885

### Published Container Image

Registry:

    ghcr.io/martinsautomates/devops-intern-final

Verified commit SHA tag:

    9abe375fb3d28cc9f50911f139bfa893634b86d7

Observed registry digest:

    sha256:eb0402d2cc61964654f3d2ccf05eab6ed3ac7e6137c9312c3e302106563baf7b

### Registry Accessibility Verification

    docker logout ghcr.io

    docker pull ghcr.io/martinsautomates/devops-intern-final:9abe375fb3d28cc9f50911f139bfa893634b86d7

The image was successfully downloaded without
GHCR authentication.

### Published Image Inspection

    BUILD_SHA=9abe375fb3d28cc9f50911f139bfa893634b86d7

    docker image inspect       ghcr.io/martinsautomates/devops-intern-final:"$BUILD_SHA"       --format '{{index .Config.Labels "org.opencontainers.image.revision"}} | {{.Size}} | {{.Config.User}}'

Observed image properties:

| Property | Value |
|----------|-------|
| Build SHA | 9abe375fb3d28cc9f50911f139bfa893634b86d7 |
| Image size | 29284635 bytes |
| Runtime user | 101:101 |
| Registry pull | Successful |

The published image is below the 60 MB limit
and retains the non-root runtime configuration.

This commit-specific image will be consumed
by the Nomad deployment in Task 5.

