
#!/usr/bin/env bash

# CrowdSec Manager
# GitHub: https://github.com/alphaclubdev/crowdsec-manager

set -uo pipefail

VERSION="1.0.0-beta.1"

# -----------------------------------
# Root and Dependency Checks
# -----------------------------------

if [[ $EUID -ne 0 ]]; then
    echo "Error: Please run as root."
    echo "Usage: sudo csm"
    exit 1
fi

for cmd in cscli systemctl python3; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: Required command not found: $cmd"
        exit 1
    fi
done

if ! cscli lapi status >/dev/null 2>&1; then
    echo "Warning: CrowdSec Local API may not be available."
    echo "Some management operations may fail."
    echo
fi

# -----------------------------------
# Load Security Module
# -----------------------------------

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

SECURITY_MODULE="$SCRIPT_DIR/security.sh"

if [[ ! -f "$SECURITY_MODULE" ]]; then
    echo "Error: Security module not found:"
    echo "$SECURITY_MODULE"
    exit 1
fi

if ! source "$SECURITY_MODULE"; then
    echo "Error: Failed to load Security module."
    exit 1
fi

# -----------------------------------
# Colors
# -----------------------------------

if [[ -t 1 ]]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    CYAN='\033[0;36m'
    NC='\033[0m'
else
    RED=''
    GREEN=''
    YELLOW=''
    CYAN=''
    NC=''
fi

# -----------------------------------
# Helper Functions
# -----------------------------------

pause() {
    echo
    read -r -p "Press Enter to continue..." _ || exit 0
}

header() {
    clear 2>/dev/null || true

    echo -e "${CYAN}"
    echo "=========================================="
    echo "             CROWDSEC MANAGER"
    echo "=========================================="
    echo -e "${NC}"
}

submenu_header() {
    local title="$1"

    clear 2>/dev/null || true

    echo "=========================================="
    echo "             $title"
    echo "=========================================="
    echo
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

show_service() {
    local service="$1"
    local status

    status=$(systemctl is-active "$service" 2>/dev/null || true)

    if [[ "$status" == "active" ]]; then
        echo -e "$service: ${GREEN}ACTIVE${NC}"
    else
        echo -e "$service: ${RED}${status:-unknown}${NC}"
    fi
}

validate_ip() {
    local ip="$1"

    python3 - "$ip" <<'PY'
import ipaddress
import sys

try:
    ipaddress.ip_address(sys.argv[1])
except ValueError:
    sys.exit(1)

sys.exit(0)
PY
}

validate_duration() {
    local duration="$1"

    [[ "$duration" =~ ^[1-9][0-9]{0,5}(s|m|h)$ ]]
}

# -----------------------------------
# IP & Protection Management
# -----------------------------------

# List Banned IPs

list_decisions() {
    submenu_header "ACTIVE DECISIONS"

    local output
    local exit_code

    if output=$(cscli decisions list 2>&1); then
        echo "$output"
    else
        exit_code=$?
        error "Unable to retrieve decisions (exit code: $exit_code)."
        echo "$output"
    fi

    pause
}

# View Security Alerts

view_alerts() {
    submenu_header "SECURITY ALERTS"

    local output
    local exit_code

    if output=$(cscli alerts list 2>&1); then
        echo "$output"
    else
        exit_code=$?
        error "Unable to retrieve alerts (exit code: $exit_code)."
        echo "$output"
    fi

    pause
}

# Ban an IP

ban_ip() {
    submenu_header "MANUAL IP BAN"

    local ip
    local duration
    local confirm

    read -r -p "Enter IP address: " ip || exit 0

    if ! validate_ip "$ip"; then
        error "Invalid IPv4 or IPv6 address."
        pause
        return
    fi

    read -r -p "Ban duration (e.g. 30m, 4h, 24h): " duration || exit 0

    if ! validate_duration "$duration"; then
        error "Invalid duration. Examples: 30s, 30m, 4h, 24h."
        pause
        return
    fi

    echo
    warning "You are about to block: $ip"
    echo "Duration: $duration"
    warning "Make sure this is not your own management IP."
    echo

    read -r -p "Confirm ban? [y/N]: " confirm || exit 0

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Operation cancelled."
        pause
        return
    fi

    if cscli decisions add \
        --ip "$ip" \
        --duration "$duration" \
        --reason "Manual block"; then

        success "IP address successfully banned."
    else
        error "Failed to ban IP address."
    fi

    pause
}

# Unban an IP

unban_ip() {
    submenu_header "REMOVE IP BAN"

    local ip
    local confirm

    read -r -p "Enter IP address: " ip || exit 0

    if ! validate_ip "$ip"; then
        error "Invalid IPv4 or IPv6 address."
        pause
        return
    fi

    echo
    warning "This will remove active decisions for: $ip"
    echo

    read -r -p "Confirm removal? [y/N]: " confirm || exit 0

    if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
        echo "Operation cancelled."
        pause
        return
    fi

    if cscli decisions delete --ip "$ip"; then
        success "IP decisions removed."
    else
        error "Failed to remove IP decisions."
    fi

    pause
}

# Bouncer Status

bouncer_status() {
    submenu_header "FIREWALL BOUNCER STATUS"

    show_service crowdsec-firewall-bouncer

    echo
    echo "Registered Bouncers:"
    cscli bouncers list || error "Unable to retrieve bouncers."

    pause
}

# -----------------------------------
# System Monitoring
# -----------------------------------

# Service Status

service_status() {
    submenu_header "SERVICE STATUS"

    show_service crowdsec
    show_service crowdsec-firewall-bouncer

    echo
    echo "CrowdSec service details:"
    systemctl status crowdsec --no-pager || true

    pause
}

# SSH Protection Status

ssh_status() {
    submenu_header "SSH PROTECTION STATUS"

    if ! command -v grep >/dev/null 2>&1; then
        error "Required command not found: grep"
        pause
        return 1
    fi

    echo "Installed SSH Collection:"

    local collections_output

    if ! collections_output=$(cscli collections list 2>&1); then
        error "Unable to retrieve installed collections."
        echo "$collections_output"
    elif printf '%s\n' "$collections_output" | grep -Fq "crowdsecurity/sshd"; then
        success "crowdsecurity/sshd is installed."
    else
        warning "SSH collection was not found."
    fi

    echo
    echo "SSH acquisition configuration:"

    if [[ -f /etc/crowdsec/acquis.d/sshd.yaml ]]; then
        echo "Found: /etc/crowdsec/acquis.d/sshd.yaml"

    elif grep -RqsF "/var/log/auth.log" \
        /etc/crowdsec/acquis.yaml \
        /etc/crowdsec/acquis.d 2>/dev/null; then

        echo "An auth.log acquisition entry was found."
    else
        warning "No auth.log acquisition entry was found."
    fi

    echo
    echo "Acquisition metrics (all log sources):"
    cscli metrics show acquisition || error "Unable to retrieve acquisition metrics."

    echo
    echo "Note: Acquisition metrics include all configured log sources,"
    echo "not only SSH."

    pause
}

# View CrowdSec Logs

view_logs() {
    submenu_header "CROWDSEC LOGS"

    if ! command -v journalctl >/dev/null 2>&1; then
        error "Required command not found: journalctl"
        pause
        return 1
    fi

    journalctl -u crowdsec -n 50 --no-pager || \
        error "Unable to retrieve CrowdSec logs."

    pause
}

# -----------------------------------
# CrowdSec Maintenance
# -----------------------------------

# Update CrowdSec Hub Index

update_hub() {
    submenu_header "UPDATE CROWDSEC HUB INDEX"

    if cscli hub update; then
        success "CrowdSec Hub index updated."
    else
        error "Hub update failed."
    fi

    pause
}

# Restart CrowdSec

restart_crowdsec() {
    submenu_header "RESTART CROWDSEC"

    if systemctl restart crowdsec; then
        if systemctl is-active --quiet crowdsec; then
            success "CrowdSec restarted and is active."
        else
            error "CrowdSec restart command succeeded, but the service is not active."
            systemctl status crowdsec --no-pager -l || true
        fi
    else
        error "Failed to restart CrowdSec."
        systemctl status crowdsec --no-pager -l || true
    fi

    pause
}

# Restart Firewall Bouncer

restart_bouncer() {
    submenu_header "RESTART FIREWALL BOUNCER"

    if systemctl restart crowdsec-firewall-bouncer; then
        if systemctl is-active --quiet crowdsec-firewall-bouncer; then
            success "Firewall Bouncer restarted and is active."
        else
            error "Bouncer restart command succeeded, but the service is not active."
            systemctl status crowdsec-firewall-bouncer --no-pager -l || true
        fi
    else
        error "Failed to restart Firewall Bouncer."
        systemctl status crowdsec-firewall-bouncer --no-pager -l || true
    fi

    pause
}

# -----------------------------------
# Settings & Information
# -----------------------------------

settings_information() {
    while true; do

        submenu_header "SETTINGS & INFORMATION"

        echo "Version: $VERSION"
        echo
        echo "CrowdSec Manager"
        echo "GitHub: https://github.com/alphaclubdev/crowdsec-manager"
        echo
        echo "Loaded Modules:"

        if declare -F security_overview >/dev/null 2>&1 &&
           declare -F security_attacker_ip_list >/dev/null 2>&1 &&
           declare -F security_alert_inspection >/dev/null 2>&1; then

            echo "Security Reports: Available"
        else
            echo "Security Reports: Incomplete or unavailable"
        fi

        echo
        echo "Required Dependencies:"

        for cmd in cscli systemctl python3; do
            if command -v "$cmd" >/dev/null 2>&1; then
                echo "  $cmd: Available"
            else
                echo "  $cmd: Missing"
            fi
        done

        echo
        echo "Optional Dependencies:"

        for cmd in grep journalctl; do
            if command -v "$cmd" >/dev/null 2>&1; then
                echo "  $cmd: Available"
            else
                echo "  $cmd: Missing"
            fi
        done

        echo
        echo "  0) Back to Main Menu"
        echo
        echo "------------------------------------------"

        local choice
        read -r -p "Select an option: " choice || exit 0

        case "$choice" in
            0) return ;;
            *)
                error "Invalid option."
                pause
                ;;
        esac

    done
}

# -----------------------------------
# 1. Security Reports Menu
# -----------------------------------

security_reports_menu() {
    while true; do

        submenu_header "SECURITY REPORTS"

        echo " 1) Security Overview"
        echo " 2) Attacker IP List"
        echo " 3) Detailed Alert Inspection"
        echo
        echo " 0) Back to Main Menu"
        echo
        echo "------------------------------------------"

        local choice
        read -r -p "Select an option: " choice || exit 0

        case "$choice" in
            1)
                security_overview
                ;;
            2)
                security_attacker_ip_list
                ;;
            3)
                security_alert_inspection
                ;;
            0)
                return
                ;;
            *)
                error "Invalid option."
                pause
                ;;
        esac

    done
}

# -----------------------------------
# 2. IP & Protection Management Menu
# -----------------------------------

protection_menu() {
    while true; do

        submenu_header "IP & PROTECTION MANAGEMENT"

        echo " 1) List Banned IPs"
        echo " 2) View Security Alerts"
        echo " 3) Ban an IP"
        echo " 4) Unban an IP"
        echo " 5) Bouncer Status"
        echo
        echo " 0) Back to Main Menu"
        echo
        echo "------------------------------------------"

        local choice
        read -r -p "Select an option: " choice || exit 0

        case "$choice" in
            1) list_decisions ;;
            2) view_alerts ;;
            3) ban_ip ;;
            4) unban_ip ;;
            5) bouncer_status ;;
            0) return ;;
            *)
                error "Invalid option."
                pause
                ;;
        esac

    done
}

# -----------------------------------
# 3. System Monitoring Menu
# -----------------------------------

system_monitoring_menu() {
    while true; do

        submenu_header "SYSTEM MONITORING"

        echo " 1) Service Status"
        echo " 2) SSH Protection Status"
        echo " 3) View CrowdSec Logs"
        echo
        echo " 0) Back to Main Menu"
        echo
        echo "------------------------------------------"

        local choice
        read -r -p "Select an option: " choice || exit 0

        case "$choice" in
            1) service_status ;;
            2) ssh_status ;;
            3) view_logs ;;
            0) return ;;
            *)
                error "Invalid option."
                pause
                ;;
        esac

    done
}

# -----------------------------------
# 4. CrowdSec Maintenance Menu
# -----------------------------------

maintenance_menu() {
    while true; do

        submenu_header "CROWDSEC MAINTENANCE"

        echo " 1) Update CrowdSec Hub Index"
        echo " 2) Restart CrowdSec"
        echo " 3) Restart Firewall Bouncer"
        echo
        echo " 0) Back to Main Menu"
        echo
        echo "------------------------------------------"

        local choice
        read -r -p "Select an option: " choice || exit 0

        case "$choice" in
            1) update_hub ;;
            2) restart_crowdsec ;;
            3) restart_bouncer ;;
            0) return ;;
            *)
                error "Invalid option."
                pause
                ;;
        esac

    done
}

# -----------------------------------
# 5. Settings & Information Menu
# -----------------------------------

# Implemented by settings_information()

# -----------------------------------
# Main Menu
# -----------------------------------

while true; do

    header

    echo " Version: $VERSION"
    echo
    echo " 1) Security Reports"
    echo " 2) IP & Protection Management"
    echo " 3) System Monitoring"
    echo " 4) CrowdSec Maintenance"
    echo " 5) Settings & Information"
    echo
    echo " 0) Exit"
    echo
    echo "------------------------------------------"

    read -r -p "Select an option: " choice || exit 0

    case "$choice" in
        1) security_reports_menu ;;
        2) protection_menu ;;
        3) system_monitoring_menu ;;
        4) maintenance_menu ;;
        5) settings_information ;;
        0)
            echo "Goodbye!"
            exit 0
            ;;
        *)
            error "Invalid option."
            pause
            ;;
    esac

done
