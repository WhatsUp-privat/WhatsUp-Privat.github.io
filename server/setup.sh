#!/usr/bin/env bash
# WhatsUp-Server einrichten (Ubuntu/Debian, als root ausfuehren)
set -euo pipefail
cd "$(dirname "$0")"

IP=$(curl -fsS https://api.ipify.org)
DOMAIN="${1:-${IP//./-}.sslip.io}"
echo "Server-Adresse: $DOMAIN"

if ! command -v docker >/dev/null; then
  curl -fsSL https://get.docker.com | sh
fi

if [ ! -s reg_token ]; then
  tr -dc 'A-HJ-NP-Z2-9' </dev/urandom | head -c 8 > reg_token
fi

sed "s/__DOMAIN__/$DOMAIN/g" tuwunel.toml.template > tuwunel.toml
sed "s/__DOMAIN__/$DOMAIN/g" Caddyfile.template > Caddyfile
docker compose up -d --build --remove-orphans

echo
echo "Fertig. Server: https://$DOMAIN"
echo "Einladungscode: $(cat reg_token)"
