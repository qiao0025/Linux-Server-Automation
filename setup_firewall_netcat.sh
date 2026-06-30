#!/bin/bash

###################################################################
# Program : setup_firewall_netcat.sh
# Purpose : Firewall + Netcat test script for SBA
# Student : Xin Q
# Student # : 
###################################################################

# ===== PERMISSION CHECK =====
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Please run as root or with sudo"
    exit 1
fi

# ===== SBA VARIABLES =====
MN="88"

SERVER_NET="30"
CLIENT_NET="31"

SERVER_IP="172.16.${SERVER_NET}.${MN}"
CLIENT_IP="172.16.${CLIENT_NET}.${MN}"
CLIENT_NET_CIDR="172.16.${CLIENT_NET}.0/24"

NC_PORT="48876"
ZONE="public"

echo "==== Installing required packages ===="
dnf install -y firewalld nmap-ncat

echo "==== Enable firewalld ===="
systemctl enable --now firewalld

echo "==== Set default zone ===="
firewall-cmd --set-default-zone="$ZONE"

echo "==== Clean old Netcat firewall rules ===="
firewall-cmd --permanent --zone="$ZONE" \
  --remove-rich-rule="rule family='ipv4' port port='${NC_PORT}' protocol='tcp' drop" 2>/dev/null || true

firewall-cmd --permanent --zone="$ZONE" \
  --remove-rich-rule="rule family='ipv4' port port='${NC_PORT}' protocol='tcp' accept" 2>/dev/null || true

firewall-cmd --permanent --zone="$ZONE" \
  --remove-rich-rule="rule family='ipv4' source address='${CLIENT_NET_CIDR}' port port='${NC_PORT}' protocol='tcp' accept" 2>/dev/null || true

firewall-cmd --permanent --zone="$ZONE" \
  --remove-port="${NC_PORT}/tcp" 2>/dev/null || true

echo "==== Allow SSH and DNS ===="
firewall-cmd --permanent --zone="$ZONE" --add-service=ssh
firewall-cmd --permanent --zone="$ZONE" --add-service=dns

echo "==== Add Netcat rule: only client subnet allowed ===="
firewall-cmd --permanent --zone="$ZONE" \
  --add-rich-rule="rule family='ipv4' source address='${CLIENT_NET_CIDR}' port port='${NC_PORT}' protocol='tcp' accept"

echo "==== Reload firewall ===="
firewall-cmd --reload

echo "==== Firewall rules ===="
firewall-cmd --list-all

echo "==== Netcat test commands ===="
echo "Server:"
echo "  sudo nc -l ${NC_PORT}"
echo
echo "Client (${CLIENT_IP}):"
echo "  nc -vz ${SERVER_IP} ${NC_PORT}"
echo "  nc ${SERVER_IP} ${NC_PORT}"
echo
echo "After connection, type: hello"

echo "==== FIREWALL + NETCAT COMPLETE ===="
