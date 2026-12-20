#!/usr/bin/env bash
# WhatsUp-Benachrichtigungsdienst auf einem Server installieren (z. B. PatsBot).
# Einmalig als root:  curl -fsSL whatsup-privat.github.io/p | bash
# Danach aktualisiert er sich alle 30 Minuten selbst.
# Laeuft dort schon ein Caddy-Container auf Port 80/443, wird nur ein eigener
# Eintrag angehaengt (mit Sicherungskopie); andere Seiten bleiben unveraendert.
set -euo pipefail
main() {
REPO=https://github.com/WhatsUp-privat/whatsup-privat.github.io.git
DIR=/opt/whatsup-push
MARK_A="# >>> WhatsUp-Push (automatisch eingefuegt)"
MARK_E="# <<< WhatsUp-Push"

command -v git >/dev/null || { apt-get update -qq && apt-get install -y -qq git; }
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh

if [ -d "$DIR/.git" ]; then
  git -C "$DIR" fetch -q origin main && git -C "$DIR" reset -q --hard origin/main
else
  git clone -q --depth 1 "$REPO" "$DIR"
fi

IP=$(curl -fsS -4 https://api.ipify.org)
DOMAIN="push.${IP//./-}.sslip.io"

# Vorhandenen Caddy-Container auf Port 80 suchen
CADDY=$(docker ps --format '{{.Names}} {{.Image}} {{.Ports}}' | awk '$2 ~ /^caddy/ && /:80->80/ {print $1; exit}')
PORTS_BUSY=0
ss -ltnH 2>/dev/null | awk '{print $4}' | grep -Eq '(:|\])(80|443)$' && PORTS_BUSY=1

if [ -n "$CADDY" ] && [ "$CADDY" != "whatsup-push-caddy-1" ]; then
  echo "Nutze vorhandenen Webserver: $CADDY"
  NET=$(docker inspect -f '{{range $k, $v := .NetworkSettings.Networks}}{{$k}} {{end}}' "$CADDY" | awk '{print $1}')
  CF=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/etc/caddy/Caddyfile"}}{{.Source}}{{end}}{{end}}' "$CADDY")
  if [ -z "$CF" ]; then
    D=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/etc/caddy"}}{{.Source}}{{end}}{{end}}' "$CADDY")
    [ -n "$D" ] && CF="$D/Caddyfile"
  fi
  [ -n "$CF" ] && [ -f "$CF" ] || { echo "ABBRUCH: Caddyfile von $CADDY nicht gefunden. Nichts veraendert."; exit 1; }

  # Push-Dienst bauen und ins Netz des Webservers haengen
  docker build -q -t whatsup-push "$DIR/server/push" >/dev/null
  NEW=$(docker image inspect -f '{{.Id}}' whatsup-push)
  CUR=$(docker inspect -f '{{.Image}}' whatsup-push 2>/dev/null || true)
  if [ "$NEW" != "$CUR" ]; then
    docker rm -f whatsup-push >/dev/null 2>&1 || true
    docker run -d --name whatsup-push --restart unless-stopped \
      -v whatsup_push_data:/data --network "$NET" whatsup-push >/dev/null
  fi

  if ! grep -qF "$MARK_A" "$CF"; then
    cp -a "$CF" "$CF.vor-whatsup.bak"
    cat >> "$CF" <<BLOCK

$MARK_A
$DOMAIN {
    handle /push/* {
        reverse_proxy whatsup-push:8080
    }
    handle /_matrix/push/* {
        reverse_proxy whatsup-push:8080
    }
    handle {
        respond "WhatsUp-Push" 200
    }
}
$MARK_E
BLOCK
    if ! docker exec "$CADDY" caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile >/tmp/whatsup-caddy.log 2>&1; then
      cp -a "$CF.vor-whatsup.bak" "$CF"
      echo "ABBRUCH: Webserver-Pruefung fehlgeschlagen, alter Zustand wiederhergestellt."
      tail -5 /tmp/whatsup-caddy.log; exit 1
    fi
    docker exec "$CADDY" caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>&1 \
      || { cp -a "$CF.vor-whatsup.bak" "$CF"; docker exec "$CADDY" caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>&1 || true; echo "ABBRUCH: Neuladen fehlgeschlagen, alter Zustand wiederhergestellt."; exit 1; }
  fi
  # Anrufe (LiveKit) daneben einrichten; Fehler dort stoppen den Push-Dienst nicht
  bash "$DIR/server/push-only/call.sh" "$CADDY" "$CF" "$NET" "$IP" \
    || echo "Anrufe: Einrichtung fehlgeschlagen (Push laeuft weiter)."
elif [ "$PORTS_BUSY" = 1 ] && ! docker ps --format '{{.Names}}' | grep -q '^whatsup-push-caddy-1$'; then
  echo "ABBRUCH: Port 80 oder 443 wird schon benutzt (kein Caddy). Es wurde nichts veraendert."
  exit 1
else
  # Freier Server: eigener Caddy
  cd "$DIR/server/push-only"
  sed "s/__DOMAIN__/$DOMAIN/g" Caddyfile.template > Caddyfile
  docker compose up -d --build --remove-orphans >/tmp/whatsup-push.log 2>&1 || { cat /tmp/whatsup-push.log; exit 1; }
fi

cat > /etc/cron.d/whatsup-push-update <<CRON
*/30 * * * * root bash $DIR/server/push-only/install.sh >/var/log/whatsup-push-update.log 2>&1
CRON

echo
echo "Fertig. WhatsUp-Benachrichtigungen laufen auf https://$DOMAIN"
}
main "$@"; exit
