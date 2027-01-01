#!/usr/bin/env bash
set -uo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "请以 root 权限运行（在命令前加 sudo）"
  exit 1
fi

echo "========================================"
echo "  正在安装国内中转服务，请稍候..."
echo "========================================"

REPO="BYDXDM/ubuntu-jump-setup@main"
BASES=(
  "https://fastly.jsdelivr.net/gh/$REPO"
  "https://gcore.jsdelivr.net/gh/$REPO"
  "https://gh-proxy.com/https://raw.githubusercontent.com/BYDXDM/ubuntu-jump-setup/main"
)

mkdir -p /opt/rustdesk
cd /opt/rustdesk

download_file() {
  local name="$1"
  for base in "${BASES[@]}"; do
    echo "正在从 $base 下载 $name ..."
    if curl --noproxy '*' -fSL --connect-timeout 10 --max-time 180 -o "$name" "$base/$name"; then
      if [ -s "$name" ]; then return 0; fi
    fi
  done
  echo "下载 $name 失败，请检查新电脑的网络连接后重试"
  return 1
}

export DEBIAN_FRONTEND=noninteractive
apt-get update -y || true
apt-get install -y curl ca-certificates ufw || true

download_file hbbs || exit 1
download_file hbbr || exit 1
chmod +x /opt/rustdesk/hbbs /opt/rustdesk/hbbr

cat > /etc/systemd/system/rustdesk-hbbs.service <<'EOF'
[Unit]
Description=RustDesk ID Server (hbbs)
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/rustdesk
ExecStart=/opt/rustdesk/hbbs -k _
Restart=always
RestartSec=5
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/rustdesk-hbbr.service <<'EOF'
[Unit]
Description=RustDesk Relay Server (hbbr)
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/rustdesk
ExecStart=/opt/rustdesk/hbbr -k _
Restart=always
RestartSec=5
LimitNOFILE=1000000

[Install]
WantedBy=multi-user.target
EOF

if command -v ufw >/dev/null 2>&1; then
  ufw allow OpenSSH >/dev/null 2>&1 || true
  ufw allow 21115/tcp >/dev/null 2>&1 || true
  ufw allow 21116/tcp >/dev/null 2>&1 || true
  ufw allow 21116/udp >/dev/null 2>&1 || true
  ufw allow 21117/tcp >/dev/null 2>&1 || true
  ufw allow 21118/tcp >/dev/null 2>&1 || true
  ufw allow 21119/tcp >/dev/null 2>&1 || true
  ufw --force enable >/dev/null 2>&1 || true
fi

systemctl daemon-reload
systemctl enable --now rustdesk-hbbs.service rustdesk-hbbr.service
sleep 4

KEY=""
if [ -f /opt/rustdesk/id_ed25519.pub ]; then
  KEY="$(cat /opt/rustdesk/id_ed25519.pub | tr -d '\r\n')"
fi
LAN_IP="$(hostname -I | awk '{print $1}')"
PUB_IP="$(curl --noproxy '*' -s -m 8 http://ip.3322.net || true)"
PUB_IP="$(echo "$PUB_IP" | tr -d '\r\n')"
IPV6="$(ip -6 addr show scope global 2>/dev/null | awk '/inet6/ {print $2}' | cut -d/ -f1 | grep -E '^[23]' | head -n1 || true)"

cat > /opt/rustdesk/连接信息.txt <<EOF
公钥: $KEY
内网IP: $LAN_IP
公网IPv4: $PUB_IP
IPv6: $IPV6
EOF

echo ""
echo "========================================================"
echo "  安装完成！请用手机把下面【拍照区域】整段拍下来"
echo "  发给 DSH 里的助手，剩下的域名和电脑连接他来弄。"
echo "========================================================"
echo "----------------【拍照区域 开始】----------------"
echo "公钥: $KEY"
echo "内网IP: $LAN_IP"
echo "公网IPv4: $PUB_IP"
echo "IPv6: $IPV6"
systemctl is-active rustdesk-hbbs rustdesk-hbbr | tr '\n' ' '
echo ""
echo "----------------【拍照区域 结束】----------------"