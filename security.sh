
#!/usr/bin/env bash
# CrowdSec Manager - Security Module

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
# Fetch CrowdSec Alerts
# ------------------------------------------

security_fetch_alerts() {
    local output

    if ! output=$("$CSCLI" alerts list -o json 2>/dev/null); then
        security_error "Unable to retrieve CrowdSec alerts."
        return 1
    fi

    if ! printf '%s' "$output" | python3 -c '
import json
import sys

try:
    data = json.load(sys.stdin)

    if isinstance(data, list):
        alerts = data
    elif isinstance(data, dict):
        alerts = data.get("alerts", [])
    else:
        sys.exit(1)

    if not isinstance(alerts, list):
        sys.exit(1)

except (json.JSONDecodeError, ValueError):
    sys.exit(1)
' ; then
        security_error "Invalid CrowdSec JSON response."
        return 1
    fi

    SECURITY_ALERTS_JSON="$output"
    return 0
}

# ------------------------------------------
# Security Overview
# ------------------------------------------

security_overview() {
    security_header

    if ! security_check_dependencies; then
        security_pause
        return 1
    fi

    echo "Collecting security information..."
    echo

    if ! security_fetch_alerts; then
        security_pause
        return 1
    fi

    printf '%s' "$SECURITY_ALERTS_JSON" | python3 -c '
import json
import sys
from collections import Counter

data = json.load(sys.stdin)

alerts = data if isinstance(data, list) else data.get("alerts", [])

unique_ips = set()
total_events = 0
scenarios = Counter()
countries = Counter()

for alert in alerts:
    source = alert.get("source") or {}

    ip = source.get("ip") or source.get("value")
    if ip:
        unique_ips.add(ip)

    total_events += alert.get("events_count") or 0

    scenario = alert.get("scenario") or "Unknown"
    scenarios[scenario] += 1

    country = source.get("cn")
    if country:
        countries[country] += 1

print("SECURITY OVERVIEW")
print("----------------------------------------")
print("Total Alerts       :", len(alerts))
print("Unique Attacker IPs:", len(unique_ips))
print("Total Events       :", total_events)

print()
print("ATTACK SCENARIOS")
print("----------------------------------------")

if scenarios:
    for name, count in scenarios.most_common():
        print("{:<35} {}".format(name, count))
else:
    print("No attack scenarios found.")

print()
print("TOP ATTACKING COUNTRIES")
print("----------------------------------------")

if countries:
    for country, count in countries.most_common(5):
        print("{:<10} {}".format(country, count))
else:
    print("No country information available.")
'

    security_pause
}

# ------------------------------------------
# Module Initialization
# ------------------------------------------

security_init() {
    security_check_dependencies
}
# ------------------------------------------
# Standalone Execution
# ------------------------------------------

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    security_overview
fi
