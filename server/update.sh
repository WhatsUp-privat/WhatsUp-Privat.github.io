#!/usr/bin/env bash
# WhatsUp-Server auf den neuesten Stand bringen und automatische Updates einschalten.
# Einmalig als root ausfuehren:
#   curl -fsSL https://raw.githubusercontent.com/WhatsUp-privat/whatsup-privat.github.io/main/server/update.sh | bash
set -euo pipefail
main() {
REPO=https://github.com/WhatsUp-privat/whatsup-privat.github.io.git

# Server-Ordner finden (dort liegt der Einladungscode)
if [ -n "${WHATSUP_DIR:-}" ]; then DIR="$WHATSUP_DIR"
else
  TOKEN=$(find / -xdev -name reg_token -path '*/server/*' -not -path '/proc/*' 2>/dev/null | head -n1 || true)
  [ -n "$TOKEN" ] || { echo "WhatsUp-Ordner nicht gefunden."; exit 1; }
  DIR=$(dirname "$TOKEN")
fi
cd "$DIR/.."
echo "WhatsUp-Ordner: $(pwd)"

git rev-parse --git-dir >/dev/null 2>&1 || git init -q
git remote remove origin 2>/dev/null || true
git remote add origin "$REPO"
git fetch -q origin main
git reset -q --hard origin/main

bash server/setup.sh >/tmp/whatsup-setup.log 2>&1 || { cat /tmp/whatsup-setup.log; exit 1; }

# Automatische Updates alle 30 Minuten
cat > /etc/cron.d/whatsup-update <<CRON
*/30 * * * * root WHATSUP_DIR=$(pwd)/server bash $(pwd)/server/update.sh >/var/log/whatsup-update.log 2>&1
CRON

echo
echo "Fertig. WhatsUp-Server ist aktuell, Benachrichtigungen laufen."
}
main "$@"; exit
