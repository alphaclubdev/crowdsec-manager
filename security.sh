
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
import sys
from datetime import datetime


# --------------------------------------
# Helpers
# --------------------------------------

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

                if isinstance(parsed, (list, dict)):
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
    if isinstance(value, list):
        value = next((v for v in value if v), None)

    if not isinstance(value, str) or not value.strip():
        return "Unknown"

    value = value.strip()

    try:
        dt = datetime.fromisoformat(value.replace("Z", "+00:00"))

        return dt.strftime("%H:%M:%S")

    except (ValueError, TypeError):
        return value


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


# --------------------------------------
# Main Inspection
# --------------------------------------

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

    if users:
        print("Target Users   :", ", ".join(users))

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
