
#!/usr/bin/env bash

# CrowdSec Manager Installer

set -e

REPO="alphaclubdev/crowdsec-manager"
BRANCH="main"

if [[ $EUID -ne 0 ]]; then
    echo "Please run as root."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    echo "Cannot identify operating system."
    exit 1
fi

source /etc/os-release

if [[ "$ID" != "ubuntu" ]]; then
    echo "This installer supports Ubuntu only."
    exit 1
fi

echo "================================="
echo "    CROWDSEC MANAGER INSTALLER"
echo "================================="
echo

echo "[1/5] Installing required packages..."

apt-get update
apt-get install -y curl ca-certificates

echo
echo "[2/5] Adding CrowdSec repository..."

curl -s https://install.crowdsec.net | sh

echo
echo "[3/5] Installing CrowdSec and IPTables Bouncer..."

apt-get update
apt-get install -y crowdsec crowdsec-firewall-bouncer-iptables

echo
echo "[4/5] Enabling CrowdSec services..."

systemctl enable --now crowdsec
systemctl enable --now crowdsec-firewall-bouncer

echo
echo "[5/5] Installing CrowdSec Manager..."

TMP_FILE=$(mktemp)
trap 'rm -f "$TMP_FILE"' EXIT

curl -fsSL \
"https://raw.githubusercontent.com/$REPO/$BRANCH/manager.sh" \
-o "$TMP_FILE"

install -m 755 "$TMP_FILE" /usr/local/bin/csm

echo
echo "================================="
echo " Installation completed!"
echo "================================="
echo
echo "CrowdSec: $(systemctl is-active crowdsec)"
echo "Firewall Bouncer: $(systemctl is-active crowdsec-firewall-bouncer)"
echo
echo "Run CrowdSec Manager using:"
echo "csm"
echo
