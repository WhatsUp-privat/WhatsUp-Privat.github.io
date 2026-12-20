# WhatsUp

Ein Ende-zu-Ende-verschlüsselter Messenger für Freunde, als Web-App.

WhatsUp ist [FluffyChat](https://github.com/krille-chan/fluffychat) mit eigenem Namen, Logo und Farben, erreichbar unter
https://whatsup-privat.github.io. Die Verschlüsselung (Matrix) stammt unverändert aus FluffyChat. Nachrichten laufen
über einen eigenen Matrix-Server (Ordner `server/`), auf dem man sich nur mit Einladungscode anmelden kann.

## So entsteht die Seite

Bei jeder Änderung auf `main` (und jeden Montag automatisch) lädt GitHub Actions die festgelegte
FluffyChat-Version, spielt `config.json` und den Ordner `branding/` ein und veröffentlicht alles
über GitHub Pages. Siehe `.github/workflows/deploy.yml`.

| Datei | Inhalt |
| --- | --- |
| `config.json` | Name, Server, Farbe für FluffyChat |
| `einladung/` | Seite zum Konto-Anlegen mit Einladungscode |
| `branding/` | App-Symbol, Logo, Hintergrund, Schrift Nunito |

## Lizenz

FluffyChat steht unter der AGPL-3.0. Deshalb ist dieses Projekt öffentlich, und die Anpassungen
stehen unter derselben Lizenz. Die Schrift Nunito steht unter der SIL Open Font License.
