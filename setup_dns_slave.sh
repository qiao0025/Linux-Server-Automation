#!/bin/bash
########################################################################
# Program : setup_dns_slave.sh
# Purpose: Configure BIND DNS SLAVE server
# Student : Xin Q
# Student # : 
########################################################################

# ===== PERMISSION CHECK =====
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: Please run as root or with sudo"
    exit 1
fi

# ===== SBA VARIABLES =====
 
MN="88"
MAJOR_DOMAIN="happy.lab"
DOMAIN="$MAJOR_DOMAIN"

SERVER_NET="30"        # RED
CLIENT_NET="31"        # BLUE
ALIAS_NET="32"

MASTER_IP="172.16.${SERVER_NET}.${MN}"
SLAVE_IP="172.16.${CLIENT_NET}.${MN}"
ALIAS_IP="172.16.${ALIAS_NET}.${MN}"

REV_ZONE="${SERVER_NET}.16.172.in-addr.arpa" 

echo "==== DNS SLAVE SETUP START ===="
if ! rpm -q bind bind-utils >/dev/null 2>&1; then
    dnf install -y bind bind-utils
else
    echo "bind and bind-utils already installed, skipping install."
fi

cp /etc/named.conf /etc/named.conf.bak.$(date +%F-%H%M%S)

cat > /etc/named.conf << EOF
options {
        listen-on port 53 { 127.0.0.1; ${SLAVE_IP}; };
        listen-on-v6 port 53 { ::1; };
        directory        "/var/named";
        dump-file       "/var/named/data/cache_dump.db";
        statistics-file "/var/named/data/named_stats.txt";
        recursing-file  "/var/named/data/named.recursing";
        secroots-file   "/var/named/data/named.secroots";

        allow-query     { localhost; 172.16.0.0/16; };
        allow-recursion { localhost; 172.16.0.0/16; };

        recursion yes;
        dnssec-validation yes;

        managed-keys-directory "/var/named/dynamic";
        pid-file "/run/named/named.pid";
        session-keyfile "/run/named/session.key";

        include "/etc/crypto-policies/back-ends/bind.config";
};

logging {
        channel default_debug {
                file "data/named.run";
                severity dynamic;
        };
};

zone "${DOMAIN}" IN {
        type slave;
        masters { ${MASTER_IP}; };
        file "slaves/fwd.${DOMAIN}";
};

zone "$REV_ZONE" IN {
        type slave;
        masters { ${MASTER_IP}; };
        file "slaves/rvs.${DOMAIN}";
};

include "/etc/named.rfc1912.zones";
include "/etc/named.root.key";
EOF

chown -R named:named /var/named/slaves
chmod 770 /var/named/slaves

named-checkconf

systemctl enable --now firewalld
firewall-cmd --permanent --add-service=dns
firewall-cmd --reload

echo "==== FIREWALL VERIFY ===="
firewall-cmd --list-all

systemctl enable --now named
systemctl restart named

echo "Waiting for zone transfer..."
rm -f /var/named/slaves/*
systemctl restart named
sleep 5

echo "==== SLAVE TEST ===="
ls -l /var/named/slaves/
dig @${SLAVE_IP} ftp.${DOMAIN}
dig @${SLAVE_IP} NS ${DOMAIN}
dig @${SLAVE_IP} MX ${DOMAIN}
dig @${SLAVE_IP} -x ${MASTER_IP}

echo "==== DNS SLAVE SETUP COMPLETE ===="
