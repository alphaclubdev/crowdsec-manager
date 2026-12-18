
#!/usr/bin/env bash

# CrowdSec Manager
# GitHub: https://github.com/alphaclubdev/crowdsec-manager

set -uo pipefail

VERSION="1.0.0-beta.1"

# -----------------------------------
# Root and dependency checks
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
# Helper functions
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
# 1. Service Status
# -----------------------------------

service_status() {
    header

    echo "SERVICE STATUS"
    echo "------------------------------------------"

    show_service crowdsec
    show_service crowdsec-firewall-bouncer

    echo
    echo "CrowdSec service details:"
    systemctl status crowdsec --no-pager || true

    pause
}

# -----------------------------------
# 2. List Banned IPs
# -----------------------------------

list_decisions() {
    header

    echo "ACTIVE DECISIONS"
    echo "------------------------------------------"

    cscli decisions list || error "Unable to retrieve decisions."

    pause
}

# -----------------------------------
# 3. View Security Alerts
# -----------------------------------

view_alerts() {
    header

    echo "SECURITY ALERTS"
    echo "------------------------------------------"

    cscli alerts list || error "Unable to retrieve alerts."

    pause
}

# -----------------------------------
# 4. Ban an IP
# -----------------------------------

ban_ip() {
    header

    echo "MANUAL IP BAN"
    echo "------------------------------------------"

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

# -----------------------------------
# 5. Unban an IP
# -----------------------------------

unban_ip() {
    header

    echo "REMOVE IP BAN"
    echo "------------------------------------------"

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

# -----------------------------------
# 6. Bouncer Status
# -----------------------------------

bouncer_status() {
    header

    echo "FIREWALL BOUNCER STATUS"
    echo "------------------------------------------"

    show_service crowdsec-firewall-bouncer

    echo
    echo "Registered Bouncers:"
    cscli bouncers list || error "Unable to retrieve bouncers."

    pause
}

# -----------------------------------
# 7. SSH Protection Status
# -----------------------------------

ssh_status() {
    header

    echo "SSH PROTECTION STATUS"
    echo "------------------------------------------"

    echo "Installed SSH Collection:"
    if cscli collections list | grep -Fq "crowdsecurity/sshd"; then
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

# -----------------------------------
# 8. Update CrowdSec Hub Index
# -----------------------------------

update_hub() {
    header

    echo "UPDATE CROWDSEC HUB INDEX"
    echo "------------------------------------------"

    if cscli hub update; then
        success "CrowdSec Hub index updated."
    else
        error "Hub update failed."
    fi

    pause
}

# -----------------------------------
# 9. Restart CrowdSec
# -----------------------------------

restart_crowdsec() {
    header

    echo "RESTART CROWDSEC"
    echo "------------------------------------------"

    if systemctl restart crowdsec; then
        success "CrowdSec restarted."
    else
        error "Failed to restart CrowdSec."
    fi

    pause
}

# -----------------------------------
# 10. Restart Firewall Bouncer
# -----------------------------------

restart_bouncer() {
    header

    echo "RESTART FIREWALL BOUNCER"
    echo "------------------------------------------"

    if systemctl restart crowdsec-firewall-bouncer; then
        success "Firewall Bouncer restarted."
    else
        error "Failed to restart Firewall Bouncer."
    fi

    pause
}

# -----------------------------------
# 11. View CrowdSec Logs
# -----------------------------------

view_logs() {
    header

    echo "CROWDSEC LOGS"
    echo "------------------------------------------"

    journalctl -u crowdsec -n 50 --no-pager || \
        error "Unable to retrieve CrowdSec logs."

    pause
}

# -----------------------------------
# Main Menu
# -----------------------------------

while true; do

    header

    echo " Version: $VERSION"
    echo
    echo " 1) Service Status"
    echo " 2) List Banned IPs"
    echo " 3) View Security Alerts"
    echo " 4) Ban an IP"
    echo " 5) Unban an IP"
    echo " 6) Bouncer Status"
    echo " 7) SSH Protection Status"
    echo " 8) Update CrowdSec Hub Index"
    echo " 9) Restart CrowdSec"
    echo "10) Restart Firewall Bouncer"
    echo "11) View CrowdSec Logs"
    echo
    echo " 0) Exit"
    echo
    echo "------------------------------------------"

    read -r -p "Select an option: " choice || exit 0

    case "$choice" in
        1) service_status ;;
        2) list_decisions ;;
        3) view_alerts ;;
        4) ban_ip ;;
        5) unban_ip ;;
        6) bouncer_status ;;
        7) ssh_status ;;
        8) update_hub ;;
        9) restart_crowdsec ;;
        10) restart_bouncer ;;
        11) view_logs ;;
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
