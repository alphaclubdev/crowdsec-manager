
#!/usr/bin/env bash

# CrowdSec Manager Uninstaller
# GitHub: https://github.com/alphaclubdev/crowdsec-manager

set -Eeuo pipefail

INSTALL_DIR="/usr/local/lib/crowdsec-manager"
COMMAND_PATH="/usr/local/bin/csm"

# -----------------------------------
# Root check
# -----------------------------------

if [[ $EUID -ne 0 ]]; then
    echo "Error: Please run this uninstaller as root."
    exit 1
fi

# -----------------------------------
# Installation check
# -----------------------------------

if [[ ! -e "$COMMAND_PATH" && ! -d "$INSTALL_DIR" ]]; then
    echo "CrowdSec Manager is not installed."
    exit 0
fi

# -----------------------------------
# Confirmation
# -----------------------------------

echo "================================="
echo "    CROWDSEC MANAGER UNINSTALLER"
echo "================================="
echo

read -rp "Are you sure you want to uninstall CrowdSec Manager? [y/N]: " confirm

if [[ "$confirm" != "y" && "$confirm" != "Y" ]]; then
    echo "Uninstallation cancelled."
    exit 0
fi

# -----------------------------------
# Remove CrowdSec Manager
# -----------------------------------

rm -f -- "$COMMAND_PATH"
rm -rf -- "$INSTALL_DIR"

echo
echo "CrowdSec Manager has been successfully removed."
echo
echo "CrowdSec and Firewall Bouncer were not modified."
echo
