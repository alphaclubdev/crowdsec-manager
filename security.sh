
#!/usr/bin/env bash
# CrowdSec Manager - Security Module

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
    alerts = data if isinstance(data, list) else data.get("alerts", [])

    if not isinstance(alerts, list):
        sys.exit(1)

    if not all(isinstance(item, dict) for item in alerts):
        sys.exit(1)

except (json.JSONDecodeError, ValueError, TypeError):
    sys.exit(1)
'; then
        security_error "Invalid CrowdSec alerts JSON response."
        return 1
    fi

    SECURITY_ALERTS_JSON="$output"
    return 0
}

# ------------------------------------------
# Fetch Active Decisions
# ------------------------------------------

security_fetch_decisions() {
    local output

    if ! output=$("$CSCLI" decisions list -o json 2>/dev/null); then
        security_error "Unable to retrieve active decisions."
        return 1
    fi

    if ! printf '%s' "$output" | python3 -c '
import json
import sys

try:
    data = json.load(sys.stdin)

    if not isinstance(data, list):
        sys.exit(1)

    for alert in data:
        if not isinstance(alert, dict):
            sys.exit(1)

        decisions = alert.get("decisions") or []

        if not isinstance(decisions, list):
            sys.exit(1)

except (json.JSONDecodeError, ValueError, TypeError):
    sys.exit(1)
'; then
        security_error "Invalid CrowdSec decisions JSON response."
        return 1
    fi

    SECURITY_DECISIONS_JSON="$output"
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

    if ! printf '%s' "$SECURITY_ALERTS_JSON" | python3 -c '
import json
import sys
from collections import Counter

try:
    data = json.load(sys.stdin)
    alerts = data if isinstance(data, list) else data.get("alerts", [])

    unique_ips = set()
    total_events = 0
    scenarios = Counter()
    ip_countries = {}

    for alert in alerts:
        if not isinstance(alert, dict):
            continue

        source = alert.get("source") or {}

        if not isinstance(source, dict):
            source = {}

        ip = source.get("ip") or source.get("value")
        country = source.get("cn")

        if isinstance(ip, str) and ip.strip():
            ip = ip.strip()
            unique_ips.add(ip)

            if isinstance(country, str) and country.strip():
                ip_countries.setdefault(ip, country.strip())

        events = alert.get("events_count")

        if isinstance(events, int) and not isinstance(events, bool):
            total_events += max(events, 0)

        scenario = alert.get("scenario") or "Unknown"

        if not isinstance(scenario, str):
            scenario = "Unknown"

        scenarios[scenario] += 1

    countries = Counter(ip_countries.values())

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

except Exception as error:
    print("[ERROR] Unable to process security data: {}".format(error))
    sys.exit(1)
'; then
        security_error "Failed to process security information."
        security_pause
        return 1
    fi

    security_pause
}

# ------------------------------------------
# Attacker IP List
# ------------------------------------------

security_attacker_ip_list() {
    security_header

    if ! security_check_dependencies; then
        security_pause
        return 1
    fi

    echo "Collecting attacker information..."
    echo

    if ! security_fetch_alerts; then
        security_pause
        return 1
    fi

    local decisions_available="true"

    if ! security_fetch_decisions; then
        decisions_available="false"
        SECURITY_DECISIONS_JSON='[]'

        echo
        echo "[WARNING] Active ban status is unavailable."
        echo
    fi

    if ! {
        printf '%s\n' "$SECURITY_ALERTS_JSON"
        printf '%s\n' "$SECURITY_DECISIONS_JSON"
        printf '%s\n' "$decisions_available"
    } | python3 -c '
import json
import re
import sys
from collections import defaultdict


def read_json_documents():
    content = sys.stdin.read()
    decoder = json.JSONDecoder()
    position = 0
    documents = []

    for _ in range(3):
        while position < len(content) and content[position].isspace():
            position += 1

        if position >= len(content):
            raise ValueError("Incomplete input data")

        value, position = decoder.raw_decode(content, position)
        documents.append(value)

    return documents


def meta_values(meta, key):
    values = []

    if not isinstance(meta, list):
        return values

    for item in meta:
        if not isinstance(item, dict):
            continue

        if item.get("key") != key:
            continue

        value = item.get("value")

        if value is None:
            continue

        if isinstance(value, str):
            value = value.strip()

            if not value:
                continue

            try:
                parsed = json.loads(value)

                if isinstance(parsed, list):
                    values.extend(parsed)
                else:
                    values.append(parsed)

            except (json.JSONDecodeError, TypeError):
                values.append(value)

        elif isinstance(value, list):
            values.extend(value)

        else:
            values.append(value)

    return values


def clean_values(values):
    result = set()

    for value in values:
        if value is None:
            continue

        value = str(value).strip()

        if not value:
            continue

        if value.lower() in ("unknown", "none", "null"):
            continue

        result.add(value)

    return result


def clean_asn(values):
    result = set()

    for value in values:
        if value is None:
            continue

        value = str(value).strip()

        if not value:
            continue

        if value in ("0", "0.0"):
            continue

        if value.lower() in ("unknown", "none", "null"):
            continue

        result.add(value)

    return result


def format_duration(value):
    if not isinstance(value, str) or not value.strip():
        return "Unknown"

    value = value.strip()

    pattern = r"(\d+(?:\.\d+)?)(ns|us|µs|ms|s|m|h)"
    matches = list(re.finditer(pattern, value))

    if not matches:
        return "Unknown"

    if "".join(match.group(0) for match in matches) != value:
        return "Unknown"

    return " ".join(match.group(0) for match in matches)


try:
    alerts, decisions_data, decisions_status = read_json_documents()

    decisions_available = (
        isinstance(decisions_status, str)
        and decisions_status.strip().lower() == "true"
    )

    if isinstance(alerts, dict):
        alerts = alerts.get("alerts", [])

    if not isinstance(alerts, list):
        raise ValueError("Invalid alerts structure")

    if not isinstance(decisions_data, list):
        raise ValueError("Invalid decisions structure")

    attackers = defaultdict(lambda: {
        "alerts": 0,
        "events": 0,
        "countries": set(),
        "as_numbers": set(),
        "as_names": set(),
        "scenarios": set(),
        "users": set(),
        "first_seen": [],
        "last_seen": []
    })

    for alert in alerts:

        if not isinstance(alert, dict):
            continue

        source = alert.get("source") or {}

        if not isinstance(source, dict):
            source = {}

        ip = source.get("ip") or source.get("value")

        if not isinstance(ip, str) or not ip.strip():
            continue

        ip = ip.strip()
        item = attackers[ip]

        item["alerts"] += 1

        event_count = alert.get("events_count")

        if isinstance(event_count, int) and not isinstance(event_count, bool):
            item["events"] += max(event_count, 0)

        events = alert.get("events") or []

        if not isinstance(events, list):
            events = []

        metadata_sources = [alert.get("meta")]

        for event in events:
            if isinstance(event, dict):
                metadata_sources.append(event.get("meta"))

        all_countries = []
        all_as_numbers = []
        all_as_names = []
        all_users = []

        for metadata in metadata_sources:
            all_countries.extend(meta_values(metadata, "IsoCode"))
            all_as_numbers.extend(meta_values(metadata, "ASNNumber"))
            all_as_names.extend(meta_values(metadata, "ASNOrg"))
            all_users.extend(meta_values(metadata, "target_user"))

        source_country = source.get("cn")

        if source_country and str(source_country).strip():
            item["countries"].add(str(source_country).strip())
        else:
            item["countries"].update(clean_values(all_countries))

        source_asn = source.get("as_number")

        if source_asn is not None and str(source_asn).strip() not in ("", "0", "0.0"):
            item["as_numbers"].add(str(source_asn).strip())
        else:
            item["as_numbers"].update(clean_asn(all_as_numbers))

        source_org = source.get("as_name")

        if source_org and str(source_org).strip():
            item["as_names"].add(str(source_org).strip())
        else:
            item["as_names"].update(clean_values(all_as_names))

        scenario = alert.get("scenario")

        if isinstance(scenario, str) and scenario.strip():
            item["scenarios"].add(scenario.strip())

        item["users"].update(clean_values(all_users))

        start = alert.get("start_at")
        end = alert.get("stop_at")

        if isinstance(start, str) and start.strip():
            item["first_seen"].append(start.strip())

        if isinstance(end, str) and end.strip():
            item["last_seen"].append(end.strip())

    active_bans = defaultdict(list)

    if decisions_available:

        for record in decisions_data:

            if not isinstance(record, dict):
                continue

            for decision in record.get("decisions") or []:

                if not isinstance(decision, dict):
                    continue

                if decision.get("type") != "ban":
                    continue

                if str(decision.get("scope", "")).lower() != "ip":
                    continue

                value = decision.get("value")

                if isinstance(value, str) and value.strip():

                    duration = format_duration(
                        decision.get("duration")
                    )

                    active_bans[value.strip()].append(duration)

    print("ATTACKER IP LIST")
    print("=" * 90)

    if not attackers:
        print("No attacker IPs found.")
        sys.exit(0)

    ordered = sorted(
        attackers.items(),
        key=lambda pair: (
            -pair[1]["events"],
            -pair[1]["alerts"],
            pair[0]
        )
    )

    for ip, item in ordered:

        print()
        print("IP Address       :", ip)
        print("Alerts           :", item["alerts"])
        print("Total Events     :", item["events"])

        print(
            "Country          :",
            ", ".join(sorted(item["countries"])) or "Unknown"
        )

        print(
            "ASN              :",
            ", ".join(sorted(item["as_numbers"])) or "Unknown"
        )

        print(
            "Organization     :",
            ", ".join(sorted(item["as_names"])) or "Unknown"
        )

        print(
            "Attack Scenarios :",
            ", ".join(sorted(item["scenarios"])) or "Unknown"
        )

        print(
            "Target Users     :",
            ", ".join(sorted(item["users"])) or "Unknown"
        )

        first = min(item["first_seen"]) if item["first_seen"] else "Unknown"
        last = max(item["last_seen"]) if item["last_seen"] else "Unknown"

        print("First Seen       :", first)
        print("Last Seen        :", last)

        if not decisions_available:

            print("Ban Status       : UNKNOWN")
            print("Remaining Time   : Unknown")

        elif ip in active_bans:

            print("Ban Status       : BANNED")
            print("Remaining Time   :", ", ".join(active_bans[ip]))

        else:

            print("Ban Status       : NOT BANNED")
            print("Remaining Time   : -")

        print("-" * 90)

    print()
    print("Total Attacker IPs:", len(attackers))
    print("Sort Order        : Total Events (Descending)")

except Exception as error:

    print("[ERROR] Unable to generate attacker report: {}".format(error))
    sys.exit(1)
'; then
        security_error "Failed to generate attacker IP report."
        security_pause
        return 1
    fi

    security_pause
}

# ------------------------------------------
# Detailed Alert Inspection
# ------------------------------------------

security_alert_inspection() {
    security_header

    if ! security_check_dependencies; then
        security_pause
        return 1
    fi

    echo "Collecting security alerts..."
    echo

    if ! security_fetch_alerts; then
        security_pause
        return 1
    fi

    # --------------------------------------
    # Display Available Alerts
    # --------------------------------------

    if ! printf '%s' "$SECURITY_ALERTS_JSON" | python3 -c '
import json
import sys

try:
    data = json.load(sys.stdin)
    alerts = data if isinstance(data, list) else data.get("alerts", [])

    if not alerts:
        print("No security alerts found.")
        sys.exit(0)

    def alert_sort_key(alert):
        try:
            return int(alert.get("id", 0))
        except (ValueError, TypeError):
            return 0

    alerts = sorted(alerts, key=alert_sort_key, reverse=True)

    print("AVAILABLE SECURITY ALERTS")
    print("=" * 115)
    print("{:<8} {:<18} {:<38} {:<9} {:<8} {}".format(
        "ID",
        "IP ADDRESS",
        "SCENARIO",
        "EVENTS",
        "COUNTRY",
        "CREATED"
    ))
    print("-" * 115)

    for alert in alerts:
        source = alert.get("source") or {}

        if not isinstance(source, dict):
            source = {}

        alert_id = alert.get("id", "Unknown")
        ip = source.get("ip") or source.get("value") or "Unknown"
        scenario = alert.get("scenario") or "Unknown"
        events = alert.get("events_count", 0)
        country = source.get("cn") or "Unknown"
        created = alert.get("created_at") or "Unknown"

        print("{:<8} {:<18} {:<38} {:<9} {:<8} {}".format(
            str(alert_id),
            str(ip)[:17],
            str(scenario)[:37],
            str(events),
            str(country)[:7],
            str(created)
        ))

    print("=" * 115)

except Exception as error:
    print("[ERROR] Unable to display alert list: {}".format(error))
    sys.exit(1)
'; then
        security_error "Failed to display available alerts."
        security_pause
        return 1
    fi

    # --------------------------------------
    # Select Alert ID
    # --------------------------------------

    echo
    local alert_id

    read -rp "Enter Alert ID to inspect (0 to cancel): " alert_id

    if [[ "$alert_id" == "0" ]]; then
        return 0
    fi

    if [[ ! "$alert_id" =~ ^[0-9]+$ ]]; then
        security_error "Invalid Alert ID."
        security_pause
        return 1
    fi

    # --------------------------------------
    # Validate Selected Alert
    # --------------------------------------

    if ! printf '%s' "$SECURITY_ALERTS_JSON" | python3 -c '
import json
import sys

selected_id = sys.argv[1]

try:
    data = json.load(sys.stdin)
    alerts = data if isinstance(data, list) else data.get("alerts", [])

    found = any(
        str(alert.get("id")) == selected_id
        for alert in alerts
        if isinstance(alert, dict)
    )

    if not found:
        sys.exit(1)

except Exception:
    sys.exit(1)
' "$alert_id"; then
        security_error "Alert ID not found."
        security_pause
        return 1
    fi

    # --------------------------------------
    # Fetch Detailed Alert Information
    # --------------------------------------

    echo
    echo "Inspecting Alert ID: $alert_id"
    echo

    local inspection_json

    if ! inspection_json=$(
        "$CSCLI" alerts inspect "$alert_id" --details -o json 2>/dev/null
    ); then
        security_error "Unable to inspect the selected alert."
        security_pause
        return 1
    fi

    # --------------------------------------
    # Display User-Friendly Alert Information
    # --------------------------------------

    if ! printf '%s' "$inspection_json" | python3 -c '
import json
import re
import sys
from datetime import datetime


def extract_meta(meta, key):
    values = []

    if isinstance(meta, dict):
        if key in meta:
            values.append(meta[key])

    elif isinstance(meta, list):
        for item in meta:
            if isinstance(item, dict) and item.get("key") == key:
                values.append(item.get("value"))

    return values


def flatten_values(values):
    result = set()

    for value in values:
        if value is None:
            continue

        if isinstance(value, str):
            value = value.strip()

            if not value:
                continue

            try:
                parsed = json.loads(value)

                if isinstance(parsed, list):
                    result.update(flatten_values(parsed))
                    continue

            except (json.JSONDecodeError, TypeError):
                pass

            if value.lower() not in ("unknown", "none", "null"):
                result.add(value)

        elif isinstance(value, list):
            result.update(flatten_values(value))

        elif isinstance(value, (int, float)):
            result.add(str(value))

    return sorted(result)


def format_timestamp(value):
    """
    Extract HH:MM:SS from CrowdSec timestamps.

    Handles formats such as:
    2026-12-18T21:16:39.687423+03:30
    2026-12-18 21:16:39.687423 +0330 +0330
    """

    if isinstance(value, list):
        value = next((v for v in value if v), None)

    if not isinstance(value, str) or not value.strip():
        return "Unknown"

    value = value.strip()

    # Extract the time directly, ignoring duplicate timezone suffixes.
    match = re.search(
        r"(?:T|\s)(\d{2}:\d{2}:\d{2})(?:\.\d+)?",
        value
    )

    if match:
        return match.group(1)

    # Fallback for timestamps that Python can parse.
    try:
        normalized = value.replace("Z", "+00:00")
        dt = datetime.fromisoformat(normalized)
        return dt.strftime("%H:%M:%S")

    except (ValueError, TypeError):
        return "Unknown"


def display(value):
    if value is None:
        return "Unknown"

    value = str(value).strip()

    return value if value else "Unknown"


def country_name(code):
    countries = {
        "US": "United States",
        "GB": "United Kingdom",
        "DE": "Germany",
        "IR": "Iran",
        "CN": "China",
        "RO": "Romania",
        "ID": "Indonesia",
        "NL": "Netherlands",
        "FR": "France",
        "RU": "Russia",
        "CA": "Canada",
        "BR": "Brazil",
        "IN": "India",
        "SG": "Singapore",
        "JP": "Japan",
        "KR": "South Korea",
        "TR": "Turkey",
        "UA": "Ukraine",
        "IT": "Italy",
        "ES": "Spain",
        "PL": "Poland"
    }

    return countries.get(str(code).upper(), display(code))


def attack_name(scenario):
    names = {
        "crowdsecurity/ssh-bf": "SSH Brute Force",
        "crowdsecurity/ssh-slow-bf": "SSH Slow Brute Force",
        "crowdsecurity/ssh-time-based-bf": "SSH Time-Based Brute Force",
        "crowdsecurity/ssh-time-based-bf_user-enum":
            "SSH Brute Force / User Enumeration",
    }

    if scenario in names:
        return names[scenario]

    if isinstance(scenario, str) and scenario.startswith("crowdsecurity/"):
        return scenario.split("/", 1)[1].replace("-", " ").title()

    return display(scenario)


try:
    alert = json.load(sys.stdin)

    if not isinstance(alert, dict):
        raise ValueError("Invalid alert response")

    source = alert.get("source") or {}

    if not isinstance(source, dict):
        source = {}

    events = alert.get("events") or []

    if not isinstance(events, list):
        events = []

    valid_events = [
        event for event in events
        if isinstance(event, dict)
    ]

    # ----------------------------------
    # Basic Information
    # ----------------------------------

    ip = source.get("ip") or source.get("value")
    country = country_name(source.get("cn"))
    organization = source.get("as_name")
    scenario = attack_name(alert.get("scenario"))

    print()
    print("ALERT DETAILS")
    print("=" * 55)

    print()
    print("Alert ID       :", display(alert.get("id")))
    print("IP Address     :", display(ip))
    print("Country        :", country)
    print("Organization   :", display(organization))

    # ----------------------------------
    # Attack Details
    # ----------------------------------

    print()
    print("-" * 55)
    print("ATTACK DETAILS")
    print("-" * 55)

    print("Attack Type    :", scenario)
    print("Total Events   :", display(alert.get("events_count", 0)))
    print("Displayed Events:", len(valid_events))

    # ----------------------------------
    # Target Users
    # ----------------------------------

    user_values = []

    user_values.extend(
        extract_meta(alert.get("meta"), "target_user")
    )

    for event in valid_events:
        user_values.extend(
            extract_meta(event.get("meta"), "target_user")
        )

    users = flatten_values(user_values)

    print(
        "Target Users   :",
        ", ".join(users) if users else "Unknown"
    )

    # ----------------------------------
    # Event Details
    # ----------------------------------

    print()
    print("-" * 55)
    print("EVENT DETAILS")
    print("-" * 55)

    for index, event in enumerate(valid_events, 1):

        meta = event.get("meta") or []

        timestamp_values = []

        if event.get("timestamp"):
            timestamp_values.append(event.get("timestamp"))

        elif event.get("time"):
            timestamp_values.append(event.get("time"))

        else:
            timestamp_values.extend(
                extract_meta(meta, "timestamp")
            )

        timestamp = format_timestamp(timestamp_values)

        target_users = flatten_values(
            extract_meta(meta, "target_user")
        )

        target_user = ", ".join(target_users) if target_users else "Unknown"

        print(
            "#{:<3} {:<12} User: {}".format(
                index,
                timestamp,
                target_user
            )
        )

    print()
    print("=" * 55)

except Exception as error:
    print("[ERROR] Unable to process alert details: {}".format(error))
    sys.exit(1)
'; then
        security_error "Failed to process detailed alert information."
        security_pause
        return 1
    fi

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
    security_attacker_ip_list
    security_alert_inspection
fi
