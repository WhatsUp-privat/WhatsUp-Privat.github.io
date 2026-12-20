#!/usr/bin/env bash
# WhatsUp-Benachrichtigungsdienst auf einem beliebigen Server installieren (z. B. PatsBot).
# Einmalig als root:  curl -fsSL whatsup-privat.github.io/p | bash
# Danach aktualisiert er sich alle 30 Minuten selbst.
set -euo pipefail
main() {
REPO=https://github.com/WhatsUp-privat/whatsup-privat.github.io.git
DIR=/opt/whatsup-push

# Ports 80/443 muessen frei sein (oder schon von uns belegt)
if [ ! -d "$DIR" ] && ss -ltnH 2>/dev/null | awk '{print $4}' | grep -Eq '(:|\])(80|443)$'; then
  echo "ABBRUCH: Port 80 oder 443 wird auf diesem Server schon benutzt. Es wurde nichts veraendert."
  ss -ltnp | grep -E ':(80|443) ' || true
  exit 1
fi

command -v git >/dev/null || { apt-get update -qq && apt-get install -y -qq git; }
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh

if [ -d "$DIR/.git" ]; then
  git -C "$DIR" fetch -q origin main && git -C "$DIR" reset -q --hard origin/main
else
  git clone -q --depth 1 "$REPO" "$DIR"
fi

IP=$(curl -fsS -4 https://api.ipify.org)
DOMAIN="${IP//./-}.sslip.io"
cd "$DIR/server/push-only"
sed "s/__DOMAIN__/$DOMAIN/g" Caddyfile.template > Caddyfile
docker compose up -d --build --remove-orphans >/tmp/whatsup-push.log 2>&1 || { cat /tmp/whatsup-push.log; exit 1; }

cat > /etc/cron.d/whatsup-push-update <<CRON
*/30 * * * * root bash $DIR/server/push-only/install.sh >/var/log/whatsup-push-update.log 2>&1
CRON

echo
echo "Fertig. WhatsUp-Benachrichtigungen laufen auf https://$DOMAIN"
}
main "$@"; exit
