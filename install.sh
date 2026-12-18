
#!/usr/bin/env bash

set -e

REPO="alphaclubdev/crowdsec-manager"
BRANCH="main"

if [[ $EUID -ne 0 ]]; then
    echo "Please run as root."
    exit 1
fi

if [[ ! -f /etc/os-release ]]; then
    echo "Unsupported operating system."
    exit 1
fi

source /etc/os-release

if [[ "$ID" != "ubuntu" ]]; then
    echo "This installer currently supports Ubuntu only."
    exit 1
fi

echo "Installing CrowdSec Manager..."

apt-get update
apt-get install -y curl ca-certificates

# Add CrowdSec repository if needed
if ! command -v cscli >/dev/null 2>&1; then
    curl -fsSL https://install.crowdsec.net | sh
    apt-get update
    apt-get install -y crowdsec
fi

# Install firewall bouncer
if command -v nft >/dev/null 2>&1; then
    apt-get install -y crowdsec-firewall-bouncer-nftables
else
    apt-get install -y crowdsec-firewall-bouncer-iptables
fi

# Enable services
systemctl enable --now crowdsec
systemctl enable --now crowdsec-firewall-bouncer

# Download manager
TMP_FILE=$(mktemp)

trap 'rm -f "$TMP_FILE"' EXIT

curl -fsSL \
"https://raw.githubusercontent.com/$REPO/$BRANCH/manager.sh" \
-o "$TMP_FILE"

install -m 755 "$TMP_FILE" /usr/local/bin/csm

echo ""
echo "================================="
echo " Installation completed!"
echo "================================="
echo ""
echo "Run the manager using:"
echo "csm"
echo ""
