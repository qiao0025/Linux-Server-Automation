#!/bin/bash
#########################################################
# Program : setup_basic_network.sh
# Purpose : Configure basic network setting for SBA server
# Course  : CST8246 Linux Network Services Administration
# Student : Xin Q
# Student # : 
#########################################################

# ===== PERMISSION CHECK =====
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Please run as root or with sudo"
    exit 1
fi
 
# ===== SBA VARIABLES =====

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

# ADDRESSES

SERVER_IP="172.16.${SERVER_NET}.${MN}/16"
CLIENT_IP="172.16.${CLIENT_NET}.${MN}/16"
ALIAS_IP="172.16.${ALIAS_NET}.${MN}/16"
DNS_IP="172.16.${SERVER_NET}.${MN}"

MINOR_DOMAIN="happy.lab"
MAJOR_DOMAIN="venus.lab"

MINOR_NC_PORT="49997"
MAJOR_NC_PORT="55445"

LAB_USER="lab"
LAB_PASS="test"
ADMIN_USER="foo"

echo "[1] Available connections:"
nmcli con show

echo "[2] Available interfaces:"
ip -br addr

echo "[3] Setting hostname..."
hostnamectl set-hostname "$HOSTNAME"

echo "[4] Configuring RED network interface: $NIC / connection: $CON_NAME"
nmcli con mod "$CON_NAME" ipv4.addresses "$SERVER_IP,$ALIAS_IP"
nmcli con mod "$CON_NAME" ipv4.method manual
nmcli con mod "$CON_NAME" ipv4.dns "$DNS_IP"
nmcli con mod "$CON_NAME" ipv4.never-default yes
nmcli con mod "$CON_NAME" connection.autoconnect yes

echo "[5] Restarting connection..."
nmcli con down "$CON_NAME"
nmcli con up "$CON_NAME"

echo "[6] Updating /etc/hosts..."
cat > /etc/hosts <<EOF
127.0.0.1 localhost localhost.localdomain
::1 localhost localhost.localdomain

# SBA hosts
172.16.${SERVER_NET}.${MN} server${MN}.example${MN}.lab server${MN}
172.16.${CLIENT_NET}.${MN} client${MN}.example${MN}.lab client${MN}
172.16.${ALIAS_NET}.${MN} alias${MN}.example${MN}.lab alias${MN}
EOF

echo "==== NETWORK VERIFY ===="
hostnamectl --static
ip -br addr 
ip route
cat /etc/resolv.conf
cat /etc/hosts

echo "==== NETWORK SETUP COMPLETE ===="
