#!/bin/sh
###################################################################################
# Program : FWrules.sh
# Purpose : SSH firewall rules for SBA
# Student : Xin Q
# Student # : 
##################################################################################

# ===== PERMISSION CHECK =====
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Please run as root or with sudo"
    exit 1
fi

# ===== SBA VARIABLES =====
MN="88"

SERVER_NET="30"        # RED
CLIENT_NET="31"        # BLUE
ALIAS_NET="32"

SERVER_IP="172.16.${SERVER_NET}.${MN}"
CLIENT_IP="172.16.${CLIENT_NET}.${MN}"
ALIAS_IP="172.16.${ALIAS_NET}.${MN}"

CLIENT_NET_CIDR="172.16.${CLIENT_NET}.0/24"
SSH_PORT="22"

echo "==== Applying SSH Firewall Rules ===="

# Stop firewalld if using iptables directly
systemctl disable --now firewalld 2>/dev/null

# Clean old rules
iptables -F
iptables -X

# Default policies
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT

# Allow Loopback
iptables -A INPUT -i lo -j ACCEPT

# Allow established traffic
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Allow SSH only from client subnet
iptables -A INPUT -p tcp -s "$CLIENT_NET_CIDR" --dport "$SSH_PORT" -j ACCEPT

# Drop SSH from everyone else
iptables -A INPUT -p tcp --dport "$SSH_PORT" -j DROP

echo "==== Current iptables Rules ===="
iptables -L -n -v --line-numbers

echo "==== SSH Firewall Rules Complete ===="

# Other rules: deny incoming traffic from all other users
