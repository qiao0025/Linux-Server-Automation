#!/bin/bash
######################################################################################
# Program : setup_dns_master_Major.sh
# Purpose: Configure BIND DNS MASTER server
# Student : Xin Q
# Student # : 
######################################################################################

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

NIC="ens192"

MAJOR_DOMAIN="yellow.lab"
DOMAIN="$MAJOR_DOMAIN"

MASTER_HOST="dns1"
SLAVE_HOST="dns2"

MASTER_IP="172.16.${SERVER_NET}.${MN}"
SLAVE_IP="172.16.${CLIENT_NET}.${MN}"
ALIAS_IP="172.16.${ALIAS_NET}.${MN}"

ZONE_FILE="/var/named/fwd.${DOMAIN}"
REV_FILE="/var/named/rvs.${DOMAIN}"
REV_ZONE="${SERVER_NET}.16.172.in-addr.arpa"
SERIAL="$(date +%Y%m%d01)"

echo "==== DNS MASTER SETUP START ===="

echo "Install BIND packages"
if ! rpm -q bind bind-utils >/dev/null 2>&1; then
    dnf install -y bind bind-utils
else
    echo "bind and bind-utils already installed, skipping install."
fi

echo "Backup named.conf"
cp /etc/named.conf /etc/named.conf.bak.$(date +%F-%H%M%S)

echo "Create named.conf"
cat > /etc/named.conf << EOF
options {
        listen-on port 53 { 127.0.0.1; ${MASTER_IP}; ${ALIAS_IP}; };
        listen-on-v6 port 53 { none; };
        directory        "/var/named";
        dump-file        "/var/named/data/cache_dump_db";
        statistics-file  "/var/named/data/named_stats.txt";
        memstatistics-file "/var/named/data/named_mem_stats.txt";
        recursing-file   "/var/named/data/named.recursing";
        secroots-file    "/var/named/data/named.secroots";

        allow-query      { localhost; 172.16.0.0/16; };
        allow-recursion  { localhost; 172.16.0.0/16; };
        allow-transfer   { ${SLAVE_IP}; };
        also-notify      { ${SLAVE_IP}; };

        recursion yes;
        dnssec-validation no;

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
        type master;
        file "fwd.${DOMAIN}";
        allow-transfer { ${SLAVE_IP}; };
        also-notify { ${SLAVE_IP}; };

};

zone "30.16.172.in-addr.arpa" IN {
        type master;
        file "rvs.${DOMAIN}";
        allow-transfer { ${SLAVE_IP}; };
        also-notify { ${SLAVE_IP}; };
};

include "/etc/named.rfc1912.zones";
include "/etc/named.root.key";
EOF

cat > "$ZONE_FILE" << EOF
\$TTL 86400
\$ORIGIN ${DOMAIN}.
@    IN SOA ${MASTER_HOST}.${DOMAIN}. dnsadm.${DOMAIN}. (
        ${SERIAL}
        28800
        14400
        604800
        10800
)
@       IN NS    ${MASTER_HOST}.${DOMAIN}.
@       IN NS    ${SLAVE_HOST}.${DOMAIN}.
${MASTER_HOST}    IN A     ${MASTER_IP}
${SLAVE_HOST}     IN A     ${ALIAS_IP}
ftp     IN A     ${MASTER_IP}
www     IN A     ${MASTER_IP}
mail    IN A     ${MASTER_IP}
@       IN MX 10 mail.${DOMAIN}.
EOF

cat > "$REV_FILE" << EOF
\$TTL 86400
@    IN SOA ${MASTER_HOST}.${DOMAIN}. dnsadm.${DOMAIN}. (
        ${SERIAL}
        28800
        14400
        604800
        10800
)
@       IN NS    ${MASTER_HOST}.${DOMAIN}.
@       IN NS    ${SLAVE_HOST}.${DOMAIN}.
${MN}   IN PTR   ${MASTER_HOST}.${DOMAIN}.
${MN}   IN PTR   ftp.${DOMAIN}.
${MN}   IN PTR   www.${DOMAIN}.
${MN}   IN PTR   mail.${DOMAIN}.
EOF

chown root:named "$ZONE_FILE" "$REV_FILE"
chmod 640 "$ZONE_FILE" "$REV_FILE"

named-checkconf
named-checkzone "$DOMAIN" "$ZONE_FILE"
named-checkzone "30.16.172.in-addr.arpa" "$REV_FILE"

systemctl enable --now firewalld
firewall-cmd --permanent --add-service=dns
firewall-cmd --reload

echo "==== FIREWALL VERIFY ===="
firewall-cmd --list-all

systemctl enable --now named
systemctl restart named

echo "==== MASTER TEST ===="
dig @${MASTER_IP} ftp.${DOMAIN}
dig @${MASTER_IP} NS ${DOMAIN}
dig @${MASTER_IP} MX ${DOMAIN}
dig @${MASTER_IP} -x ${MASTER_IP}

echo "==== DNS MASTER SETUP COMPLETE ===="

