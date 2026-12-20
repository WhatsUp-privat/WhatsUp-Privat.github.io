# WhatsUp

Ein Ende-zu-Ende-verschlüsselter Messenger für Freunde, als Web-App.

WhatsUp ist [Cinny](https://github.com/cinnyapp/cinny) mit eigenem Namen, Logo und Farben, erreichbar unter
https://whatsup-privat.github.io. Die Verschlüsselung (Matrix) stammt unverändert aus Cinny. Nachrichten laufen
über einen eigenen Matrix-Server (Ordner `server/`), auf dem man sich nur mit Einladungscode anmelden kann.

## So entsteht die Seite

Bei jeder Änderung auf `main` (und jeden Montag automatisch) lädt GitHub Actions die festgelegte
Cinny-Version, spielt `config.json` und den Ordner `branding/` ein und veröffentlicht alles
über GitHub Pages. Siehe `.github/workflows/deploy.yml`.

| Datei | Inhalt |
| --- | --- |
| `config.json` | Server-Einstellungen für Cinny |
| `scripts/rebrand.py` | ersetzt Name und Logo von Cinny |
| `branding/` | App-Symbol, Logo, Hintergrund, Schrift Nunito |

## Lizenz

Cinny steht unter der AGPL-3.0. Deshalb ist dieses Projekt öffentlich, und die Anpassungen
stehen unter derselben Lizenz. Die Schrift Nunito steht unter der SIL Open Font License.
