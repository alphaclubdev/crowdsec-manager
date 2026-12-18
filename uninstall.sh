
#!/usr/bin/env bash

# CrowdSec Manager Uninstaller

set -e

if [[ $EUID -ne 0 ]]; then
    echo "Please run as root."
    exit 1
fi

echo "================================="
echo "    CROWDSEC MANAGER UNINSTALLER"
echo "================================="
echo

if [[ ! -f /usr/local/bin/csm ]]; then
    echo "CrowdSec Manager is not installed."
    exit 0
fi

read -rp "Are you sure you want to uninstall CrowdSec Manager? [y/N]: " confirm

if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
    echo "Uninstallation cancelled."
    exit 0
fi

rm -f /usr/local/bin/csm

echo
echo "CrowdSec Manager has been successfully removed."
echo
echo "CrowdSec and Firewall Bouncer were not modified."
echo
