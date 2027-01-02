#!/usr/bin/env bash
# Read-only IPv6 readiness probe (no secrets). One-shot.
echo "SVC: $(systemctl is-active rustdesk-hbbs rustdesk-hbbr jump-poller dsh-jump-gateway jump-banner 2>&1 | tr '\n' ' ')"
echo "IP6: $(ip -6 addr show scope global 2>/dev/null | awk '/inet6/{printf "%s ",$2}')"
echo "RT6: $(ip -6 route show default 2>/dev/null | tr '\n' ' ')"
echo "V6TCP: $(ss -6 -tln 2>/dev/null | awk 'NR>1{print $4}' | grep -E ':(22|18443|2111[5-9])$' | sort -u | tr '\n' ' ')"
echo "V4TCP: $(ss -4 -tln 2>/dev/null | awk 'NR>1{print $4}' | grep -E ':(22|18443|2111[5-9])$' | sort -u | tr '\n' ' ')"
echo "V6UDP: $(ss -6 -uln 2>/dev/null | awk 'NR>1{print $4}' | grep -E ':21116$' | sort -u | tr '\n' ' ')"
echo "UFW: $(ufw status verbose 2>/dev/null | grep -E 'Status:|22|18443|21115|21116|21117|21118|21119' | tr '\n' ' ')"
echo "SAN: $(openssl x509 -in /etc/dsh-remote-gateway/tls/cert.pem -noout -ext subjectAltName 2>&1 | tr '\n' ' ')"
echo "GWHOST: $(python3 -c 'import json;c=json.load(open("/etc/dsh-remote-gateway/gateway.json"));print("host="+str(c.get("host")),"port="+str(c.get("port")),"hosts="+",".join(c.get("hosts",[])))' 2>&1)"
echo "GWENV: $(systemctl show -p Environment dsh-jump-gateway.service 2>/dev/null | tr ' ' '\n' | grep -E 'DSH_GATEWAY_HOST|DSH_GATEWAY_PORT' | tr '\n' ' ')"
