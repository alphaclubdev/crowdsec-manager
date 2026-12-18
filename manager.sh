
#!/usr/bin/env bash

# CrowdSec Manager
# Simple CLI management tool

if [[ $EUID -ne 0 ]]; then
    echo "Please run this script as root."
    exit 1
fi

if ! command -v cscli >/dev/null 2>&1; then
    echo "CrowdSec is not installed."
    exit 1
fi

pause() {
    echo
    read -rp "Press Enter to continue..."
}

while true; do
    clear

    echo "================================="
    echo "        CROWDSEC MANAGER"
    echo "================================="
    echo
    echo "1) Service Status"
    echo "2) List Banned IPs"
    echo "3) View Security Alerts"
    echo "4) Ban an IP"
    echo "5) Unban an IP"
    echo "6) Restart CrowdSec"
    echo "7) Bouncer Status"
    echo
    echo "0) Exit"
    echo
    read -rp "Select an option: " choice

    case "$choice" in

        1)
            systemctl status crowdsec --no-pager
            pause
            ;;

        2)
            cscli decisions list
            pause
            ;;

        3)
            cscli alerts list
            pause
            ;;

        4)
            read -rp "Enter IP address: " ip
            read -rp "Ban duration (e.g. 4h, 1d): " duration
            cscli decisions add --ip "$ip" \
                --duration "$duration" \
                --reason "Manual block"
            pause
            ;;

        5)
            read -rp "Enter IP address: " ip
            cscli decisions delete --ip "$ip"
            pause
            ;;

        6)
            systemctl restart crowdsec
            echo "CrowdSec restarted."
            pause
            ;;

        7)
            cscli bouncers list
            pause
            ;;

        0)
            echo "Goodbye!"
            exit 0
            ;;

        *)
            echo "Invalid option."
            pause
            ;;

    esac
done
