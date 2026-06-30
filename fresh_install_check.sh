#!/bin/bash
#########################################################
# Program : fresh_install_check.sh 
# Purpose : Check SBA fresh installation update
# Course  : CST8246 Linux Network Services Administration
# Student : Xin Q
# Student # : 
#########################################################

echo
echo "===== $(date) ====="

echo
echo "===== SOFTWARE ====="
rpm -q bind bind-utils openssh-server firewalld vim-enhanced

echo
echo "===== HOSTNAME ====="
hostnamectl --static

echo
echo "===== NETWORK ====="
hostname
ip -br addr
ip route

echo
echo "===== DNS RESOLVER ====="
cat /etc/resolv.conf

echo
echo "===== SERVICES ====="
systemctl is-active NetworkManager
systemctl is-active firewalld
systemctl is-enabled NetworkManager
systemctl is-enabled firewalld

echo
echo "===== TOOLS ====="
command -v dig
command -v host
command -v nslookup
command -v named-checkconf
command -v named-checkzone
command -v ssh
command -v nc

echo
echo "==== INTERNET TEST ===="
ping -c 2 google.com >/dev/null && echo "Internet DNS OK"
