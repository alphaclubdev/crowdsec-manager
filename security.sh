
#!/usr/bin/env bash
# CrowdSec Manager - Security Module

set -uo pipefail

# ------------------------------------------
# Security Module Configuration
# ------------------------------------------

CSCLI="${CSCLI:-cscli}"

# ------------------------------------------
# Output Helpers
# ------------------------------------------

security_header() {
    clear

    echo "========================================"
    echo "           SECURITY REPORTS"
    echo "========================================"
    echo
}

security_pause() {
    echo
    read -rp "Press Enter to continue..."
}

security_error() {
    echo "[ERROR] $1"
}

security_success() {
    echo "[SUCCESS] $1"
}

# ------------------------------------------
# Dependency Checks
# ------------------------------------------

security_check_dependencies() {
    if ! command -v "$CSCLI" >/dev/null 2>&1; then
        security_error "CrowdSec CLI (cscli) is not installed."
        return 1
    fi

    if ! command -v python3 >/dev/null 2>&1; then
        security_error "Python3 is not installed."
        return 1
    fi

    return 0
}

# ------------------------------------------
# JSON Data Validation
# ------------------------------------------

security_validate_json() {
    python3 -c '
import json
import sys

try:
    json.load(sys.stdin)
except (json.JSONDecodeError, ValueError):
    sys.exit(1)
'
}

# ------------------------------------------
# Module Initialization
# ------------------------------------------

security_init() {
    security_check_dependencies || return 1
    return 0
}
