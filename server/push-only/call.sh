#!/usr/bin/env bash
# WhatsUp-Anrufe (LiveKit + Token-Dienst) neben dem Push-Dienst einrichten.
# Wird von install.sh aufgerufen:  call.sh <caddy-container> <caddyfile> <netz> <ip>
# Die Anrufe sind Ende-zu-Ende verschluesselt: der Server leitet nur
# verschluesselte Audio-/Video-Pakete weiter.
set -euo pipefail
CADDY=$1; CF=$2; NET=$3; IP=$4
HOMESERVER=5-222-12-174.sslip.io
DOMAIN="call.${IP//./-}.sslip.io"
CDIR=/opt/whatsup-call
LK_IMAGE=livekit/livekit-server:v1.14.1
JWT_IMAGE=ghcr.io/element-hq/lk-jwt-service:0.10.0
MARK_A="# >>> WhatsUp-Anrufe (automatisch eingefuegt)"
MARK_E="# <<< WhatsUp-Anrufe"

mkdir -p "$CDIR"
chmod 700 "$CDIR"
if [ ! -f "$CDIR/keys.env" ]; then
  KEY="whatsup$(head -c 6 /dev/urandom | od -An -tx1 | tr -d ' \n')"
  SECRET=$(head -c 32 /dev/urandom | od -An -tx1 | tr -d ' \n')
  printf 'LIVEKIT_KEY=%s\nLIVEKIT_SECRET=%s\n' "$KEY" "$SECRET" > "$CDIR/keys.env"
  chmod 600 "$CDIR/keys.env"
fi
# shellcheck disable=SC1091
. "$CDIR/keys.env"

cat > "$CDIR/livekit.yaml.neu" <<YAML
port: 7880
rtc:
  tcp_port: 7881
  udp_port: 7882
  use_external_ip: false
  node_ip: $IP
keys:
  $LIVEKIT_KEY: $LIVEKIT_SECRET
logging:
  level: warn
YAML
CHANGED=0
if ! cmp -s "$CDIR/livekit.yaml.neu" "$CDIR/livekit.yaml"; then
  mv "$CDIR/livekit.yaml.neu" "$CDIR/livekit.yaml"; CHANGED=1
else
  rm -f "$CDIR/livekit.yaml.neu"
fi
chmod 644 "$CDIR/livekit.yaml"

# Firewall auf dem Server (falls ufw aktiv ist)
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then
  ufw allow 7881/tcp >/dev/null
  ufw allow 7882/udp >/dev/null
fi

laeuft_mit() { [ "$(docker inspect -f '{{.Config.Image}} {{.State.Running}}' "$1" 2>/dev/null)" = "$2 true" ]; }

if [ "$CHANGED" = 1 ] || ! laeuft_mit whatsup-livekit "$LK_IMAGE"; then
  docker rm -f whatsup-livekit >/dev/null 2>&1 || true
  docker run -d --name whatsup-livekit --restart unless-stopped --network "$NET" \
    -p 7881:7881/tcp -p 7882:7882/udp \
    -v "$CDIR/livekit.yaml:/etc/livekit.yaml:ro" \
    "$LK_IMAGE" --config /etc/livekit.yaml >/dev/null
fi

if [ "$CHANGED" = 1 ] || ! laeuft_mit whatsup-lkjwt "$JWT_IMAGE"; then
  docker rm -f whatsup-lkjwt >/dev/null 2>&1 || true
  docker run -d --name whatsup-lkjwt --restart unless-stopped --network "$NET" \
    --env-file "$CDIR/keys.env" \
    -e LIVEKIT_URL="wss://$DOMAIN" \
    -e LIVEKIT_FULL_ACCESS_HOMESERVERS="$HOMESERVER" \
    "$JWT_IMAGE" >/dev/null
fi

if ! grep -qF "$MARK_A" "$CF"; then
  cp -a "$CF" "$CF.vor-anrufe.bak"
  cat >> "$CF" <<BLOCK

$MARK_A
$DOMAIN {
    handle /sfu/* {
        reverse_proxy whatsup-lkjwt:8080
    }
    handle /healthz {
        reverse_proxy whatsup-lkjwt:8080
    }
    handle {
        reverse_proxy whatsup-livekit:7880
    }
}
$MARK_E
BLOCK
  if ! docker exec "$CADDY" caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile >/tmp/whatsup-call-caddy.log 2>&1 \
     || ! docker exec "$CADDY" caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile >>/tmp/whatsup-call-caddy.log 2>&1; then
    cp -a "$CF.vor-anrufe.bak" "$CF"
    docker exec "$CADDY" caddy reload --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>&1 || true
    echo "Anrufe: Webserver-Eintrag fehlgeschlagen, alter Zustand wiederhergestellt."
    tail -5 /tmp/whatsup-call-caddy.log
    exit 1
  fi
fi
echo "Anrufe laufen auf https://$DOMAIN"
