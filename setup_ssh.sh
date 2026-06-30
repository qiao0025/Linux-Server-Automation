#!/bin/sh

##################################################################################
# Program : setup_ssh.sh
# Purpose : Configure SBA ssh 
# Student : Xin Q
# Student # : 
##################################################################################

# ===== PERMISSION CHECK =====
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Please run as root or with sudo"
    exit 1
fi

# ===== SBA VARIABLES ====
MN="88"

# NETWORK NUMBERS
SERVER_NET="30"        # RED
CLIENT_NET="31"        # BLUE
ALIAS_NET="32"

# INTERFACE
NIC="ens192"
CON_NAME=$(nmcli -t -f NAME,DEVICE con show --active | awk -F: -v dev="$NIC" '$2==dev {print $1; exit}')
if [ -z "$CON_NAME" ]; then
    echo "ERROR: No active connection found for NIC $NIC"
    nmcli con show
    ip -br addr
    exit 1
fi

# HOSTNAMES
HOSTNAME="server${MN}.example${MN}.lab"

# IP ADDRESSES
SERVER_IP="172.16.${SERVER_NET}.${MN}"
CLIENT_IP="172.16.${CLIENT_NET}.${MN}"
ALIAS_IP="172.16.${ALIAS_NET}.${MN}"

# USERS
LAB_USER="lab"
LAB_PASS="test"
ADMIN_USER="foo"

echo "Install SSH packages"
sudo dnf install -y openssh-server openssh-clients 

echo "Start SSH service"
sudo systemctl enable --now sshd

echo "Add alias IP"
sudo nmcli connection modify "$CON_NAME" +ipv4.addresses "$ALIAS_IP/16"
sudo nmcli connection up "$CON_NAME"

echo "Backup sshd config"
sudo cp /etc/ssh/sshd_config /etc/ssh/sshd_config.bak

echo "Add SSH settings"
sudo grep -q "ListenAddress $SERVER_IP" /etc/ssh/sshd_config || echo "ListenAddress $SERVER_IP" | sudo tee -a /etc/ssh/sshd_config

sudo grep -q "ListenAddress $ALIAS_IP" /etc/ssh/sshd_config || echo "ListenAddress $ALIAS_IP" | sudo tee -a /etc/ssh/sshd_config

sudo grep -q "PermitRootLogin no" /etc/ssh/sshd_config || echo "PermitRootLogin no" | sudo tee -a /etc/ssh/sshd_config

sudo grep -q "PubkeyAuthentication yes" /etc/ssh/sshd_config || echo "PubkeyAuthentication yes" | sudo tee -a /etc/ssh/sshd_config

echo "Check SSH config"
sudo sshd -t

echo "Restart SSH"
sudo systemctl restart sshd

echo "Verify"
ip addr show "$CON_NAME"
sudo systemctl status sshd --no-pager
grep -E "ListenAddress|PermitRootLogin|PubkeyAuthentication" /etc/ssh/sshd_config


