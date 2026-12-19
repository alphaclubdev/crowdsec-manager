
#!/usr/bin/env bash

# CrowdSec Manager Installer
# GitHub: https://github.com/alphaclubdev/crowdsec-manager

set -Eeuo pipefail

REPO="alphaclubdev/crowdsec-manager"
BRANCH="main"

INSTALL_DIR="/usr/local/lib/crowdsec-manager"
MANAGER_PATH="$INSTALL_DIR/manager.sh"
SECURITY_PATH="$INSTALL_DIR/security.sh"
COMMAND_PATH="/usr/local/bin/csm"

ACQUISITION_DIR="/etc/crowdsec/acquis.d"
SSH_ACQUISITION="$ACQUISITION_DIR/sshd.yaml"

# -----------------------------------
# Root check
# -----------------------------------

if [[ $EUID -ne 0 ]]; then
    echo "Error: Please run this installer as root."
    exit 1
fi

# -----------------------------------
# Operating system check
# -----------------------------------

if [[ ! -f /etc/os-release ]]; then
    echo "Error: Cannot identify operating system."
    exit 1
fi

source /etc/os-release

if [[ "${ID:-}" != "ubuntu" ]]; then
    echo "Error: This installer supports Ubuntu only."
    exit 1
fi

if [[ "${VERSION_ID:-}" != "22.04" && "${VERSION_ID:-}" != "24.04" ]]; then
    echo "Error: Supported versions are Ubuntu 22.04 and 24.04."
    exit 1
fi

# -----------------------------------
# Installer header
# -----------------------------------

echo
echo "========================================"
echo "       CROWDSEC MANAGER INSTALLER"
echo "========================================"
echo

# -----------------------------------
# Step 1: Install dependencies
# -----------------------------------

echo "[1/6] Installing required packages..."

export DEBIAN_FRONTEND=noninteractive

apt-get update
apt-get install -y curl ca-certificates python3

# -----------------------------------
# Step 2: Add CrowdSec repository
# -----------------------------------

echo
echo "[2/6] Adding official CrowdSec repository..."

curl -fsSL https://install.crowdsec.net | sh

# -----------------------------------
# Step 3: Install CrowdSec and Bouncer
# -----------------------------------

echo
echo "[3/6] Installing CrowdSec and IPTables Bouncer..."

apt-get update

apt-get install -y \
    crowdsec \
    crowdsec-firewall-bouncer-iptables

# -----------------------------------
# Step 4: Install SSH protection
# -----------------------------------

echo
echo "[4/6] Installing SSH protection..."

cscli hub update

cscli collections install crowdsecurity/sshd

mkdir -p "$ACQUISITION_DIR"

# Configure SSH log acquisition only if needed.
if [[ -f /var/log/auth.log ]]; then

    if [[ -f "$SSH_ACQUISITION" ]]; then
        echo "Existing SSH acquisition configuration found."
    elif grep -RqsF "/var/log/auth.log" \
        /etc/crowdsec/acquis.yaml \
        "$ACQUISITION_DIR" 2>/dev/null; then

        echo "SSH log acquisition is already configured."

    else
        cat > "$SSH_ACQUISITION" <<'EOF'
filenames:
  - /var/log/auth.log
labels:
  type: syslog
EOF

        echo "SSH log acquisition configured."
    fi

else
    echo "WARNING: /var/log/auth.log was not found."
    echo "SSH log acquisition needs manual configuration."
fi

# -----------------------------------
# Step 5: Enable CrowdSec services
# -----------------------------------

echo
echo "[5/6] Enabling CrowdSec services..."

systemctl enable --now crowdsec

systemctl restart crowdsec

systemctl enable --now crowdsec-firewall-bouncer

# -----------------------------------
# Step 6: Install CrowdSec Manager
# -----------------------------------

echo
echo "[6/6] Installing CrowdSec Manager..."

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

# Download both required files.

curl -fsSL \
    "https://raw.githubusercontent.com/$REPO/$BRANCH/manager.sh" \
    -o "$TMP_DIR/manager.sh"

curl -fsSL \
    "https://raw.githubusercontent.com/$REPO/$BRANCH/security.sh" \
    -o "$TMP_DIR/security.sh"

# Validate downloaded files.

if [[ ! -s "$TMP_DIR/manager.sh" || ! -s "$TMP_DIR/security.sh" ]]; then
    echo "Error: Failed to download required manager files."
    exit 1
fi

if ! bash -n "$TMP_DIR/manager.sh"; then
    echo "Error: manager.sh contains a Bash syntax error."
    exit 1
fi

if ! bash -n "$TMP_DIR/security.sh"; then
    echo "Error: security.sh contains a Bash syntax error."
    exit 1
fi

# Install both files in the same directory.

install -d -m 755 "$INSTALL_DIR"

install -m 755 "$TMP_DIR/manager.sh" "$MANAGER_PATH"
install -m 644 "$TMP_DIR/security.sh" "$SECURITY_PATH"

# Create the command launcher.

cat > "$TMP_DIR/csm" <<'EOF'
#!/usr/bin/env bash
exec /usr/local/lib/crowdsec-manager/manager.sh "$@"
EOF

install -m 755 "$TMP_DIR/csm" "$COMMAND_PATH"

# -----------------------------------
# Installation summary
# -----------------------------------

echo
echo "========================================"
echo "       INSTALLATION COMPLETED"
echo "========================================"
echo

echo "CrowdSec:"
systemctl is-active crowdsec || true

echo
echo "Firewall Bouncer:"
systemctl is-active crowdsec-firewall-bouncer || true

echo
echo "Installed SSH collection:"
cscli collections list | grep -F "crowdsecurity/sshd" || true

echo
echo "Manager command:"
echo "csm"

echo
echo "Installation directory:"
echo "$INSTALL_DIR"

echo
echo "Check log acquisition using:"
echo "cscli metrics show acquisition"

echo
echo "========================================"
echo "       Thank you for using CSM"
echo "========================================"
