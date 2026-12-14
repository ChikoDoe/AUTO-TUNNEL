#!/usr/bin/env bash
set -euo pipefail

if [[ "$EUID" -ne 0 ]]; then
  echo "Jalankan sebagai root: sudo bash $0"
  exit 1
fi

read -rp "Masukkan Host VPN (contoh: idn31.tunnel.id): " VPN_HOST
read -rp "Masukkan Port SSTP [default: 443]: " VPN_PORT
VPN_PORT="${VPN_PORT:-443}"
read -rp "Masukkan Username VPN: " VPN_USER
read -rsp "Masukkan Password VPN: " VPN_PASS
echo ""

if [[ -z "$VPN_HOST" || -z "$VPN_USER" || -z "$VPN_PASS" ]]; then
  echo "Error: Host, Username, dan Password tidak boleh kosong."
  exit 1
fi

echo "[1/5] Membersihkan konfigurasi SSTP lama..."
systemctl stop sstp-tunnel-stb.service 2>/dev/null || true
systemctl disable sstp-tunnel-stb.service 2>/dev/null || true
pkill -f "sstpc.*${VPN_HOST}" 2>/dev/null || true
rm -f /etc/ppp/peers/tunnel-stb /etc/systemd/system/sstp-tunnel-stb.service
sed -i "/[[:space:]]${VPN_HOST}[[:space:]]/d" /etc/ppp/chap-secrets 2>/dev/null || true

echo "[2/5] Memastikan paket sstp-client dan ppp terpasang..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sstp-client ppp

echo "[3/5] Menyimpan kredensial dan konfigurasi peer PPP..."
mkdir -p /etc/ppp/peers
touch /etc/ppp/chap-secrets
chmod 600 /etc/ppp/chap-secrets
echo "\"${VPN_USER}\" ${VPN_HOST} \"${VPN_PASS}\" *" >> /etc/ppp/chap-secrets

cat > /etc/ppp/peers/tunnel-stb <<EOF
remotename ${VPN_HOST}
linkname tunnel-stb
ipparam tunnel-stb
pty "sstpc --ipparam tunnel-stb --nolaunchpppd --cert-warn ${VPN_HOST}:${VPN_PORT}"
name ${VPN_USER}
plugin sstp-rpc-plugin.so
noauth
refuse-eap
refuse-pap
refuse-chap
refuse-mschap
require-mschap-v2
nobsdcomp
nodeflate
nodefaultroute
usepeerdns
persist
maxfail 0
holdoff 10
lcp-echo-interval 15
lcp-echo-failure 3
EOF

if ! find /usr/lib -name "sstp-rpc-plugin.so" 2>/dev/null | grep -q .; then
  sed -i '/plugin sstp-rpc-plugin.so/d' /etc/ppp/peers/tunnel-stb
fi

echo "[4/5] Membuat systemd service auto-start & auto-reconnect..."
cat > /etc/systemd/system/sstp-tunnel-stb.service <<EOF
[Unit]
Description=SSTP VPN Tunnel (${VPN_HOST})
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/sbin/pppd call tunnel-stb nodetach
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

echo "[5/5] Menyalakan service SSTP..."
systemctl daemon-reload
systemctl enable --now sstp-tunnel-stb.service
sleep 5

echo "=== STATUS SERVICE ==="
systemctl status sstp-tunnel-stb.service --no-pager -l | head -n 15
echo "=== INTERFACE PPP0 ==="
ip -4 addr show ppp0 || echo "Interface ppp0 belum muncul, cek: journalctl -u sstp-tunnel-stb.service -n 30"
