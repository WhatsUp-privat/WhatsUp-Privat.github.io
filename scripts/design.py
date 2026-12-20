"""WhatsUp-Design (sQueeze-Look) in den FluffyChat-Quellcode einsetzen.

Aufruf: python3 scripts/design.py <fluffychat-quellordner> <ordner-mit-nunito-ttf>
Bricht ab, wenn eine Stelle im Quellcode nicht gefunden wird (neue FluffyChat-Version).
"""
import pathlib
import re
import shutil
import sys

src = pathlib.Path(sys.argv[1])
fonts = pathlib.Path(sys.argv[2])


def ersetze(datei, alt, neu, regex=False):
    p = src / datei
    s = p.read_text(encoding="utf-8")
    if regex:
        s2, n = re.subn(alt, neu, s, count=1, flags=re.S)
    else:
        n = s.count(alt)
        s2 = s.replace(alt, neu, 1)
    if n < 1:
        sys.exit(f"Stelle nicht gefunden in {datei}: {alt[:60]!r}")
    p.write_text(s2, encoding="utf-8")


# 1) Schrift Nunito einbinden
ziel = src / "assets" / "fonts"
ziel.mkdir(parents=True, exist_ok=True)
for f in fonts.glob("Nunito-*.ttf"):
    shutil.copy(f, ziel / f.name)
ersetze(
    "pubspec.yaml",
    "  uses-material-design: true\n",
    "  uses-material-design: true\n"
    "  fonts:\n"
    "    - family: Nunito\n"
    "      fonts:\n"
    "        - asset: assets/fonts/Nunito-Regular.ttf\n"
    "        - asset: assets/fonts/Nunito-SemiBold.ttf\n"
    "          weight: 500\n"
    "        - asset: assets/fonts/Nunito-SemiBold.ttf\n"
    "          weight: 600\n"
    "        - asset: assets/fonts/Nunito-Bold.ttf\n"
    "          weight: 700\n"
    "        - asset: assets/fonts/Nunito-ExtraBold.ttf\n"
    "          weight: 800\n"
    "        - asset: assets/fonts/Nunito-ExtraBold.ttf\n"
    "          weight: 900\n",
)

# 2) Farben: immer dunkel, feste sQueeze-Palette
ersetze(
    "lib/config/themes.dart",
    r"final colorScheme = ColorScheme\.fromSeed\(.*?\);",
    """final colorScheme = brightness == Brightness.light
        ? ColorScheme.fromSeed(
            brightness: Brightness.light,
            seedColor: const Color(0xFF3F5BD8),
            dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
          ).copyWith(
            primary: const Color(0xFF3F5BD8),
            onPrimary: const Color(0xFFFFFFFF),
            primaryContainer: const Color(0xFFDCE3FF),
            onPrimaryContainer: const Color(0xFF14204A),
            secondary: const Color(0xFFA8771F),
            onSecondary: const Color(0xFFFFFFFF),
            secondaryContainer: const Color(0xFFE4E9FA),
            onSecondaryContainer: const Color(0xFF14204A),
            tertiary: const Color(0xFF2E9E5E),
            onTertiary: const Color(0xFFFFFFFF),
            tertiaryContainer: const Color(0xFFEDEFF4),
            onTertiaryContainer: const Color(0xFF14161B),
            error: const Color(0xFFC93C4A),
            surface: const Color(0xFFF3F4F7),
            onSurface: const Color(0xFF14161B),
            onSurfaceVariant: const Color(0xFF5E6472),
            surfaceContainerLowest: const Color(0xFFFFFFFF),
            surfaceContainerLow: const Color(0xFFF8F9FB),
            surfaceContainer: const Color(0xFFFFFFFF),
            surfaceContainerHigh: const Color(0xFFE9ECF3),
            surfaceContainerHighest: const Color(0xFFE0E4EC),
            outline: const Color(0xFFB5BAC6),
            outlineVariant: const Color(0xFFDDE0E7),
          )
        : ColorScheme.fromSeed(
      brightness: Brightness.dark,
      seedColor: const Color(0xFF6D8BFF),
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    ).copyWith(
      primary: const Color(0xFF6D8BFF),
      onPrimary: const Color(0xFF0A0B0F),
      primaryContainer: const Color(0xFF2B3C72),
      onPrimaryContainer: const Color(0xFFF1F3F8),
      secondary: const Color(0xFFD9A650),
      onSecondary: const Color(0xFF0A0B0F),
      secondaryContainer: const Color(0xFF223058),
      onSecondaryContainer: const Color(0xFFF1F3F8),
      tertiary: const Color(0xFF62D48F),
      onTertiary: const Color(0xFF0A0B0F),
      tertiaryContainer: const Color(0xFF1C1F26),
      onTertiaryContainer: const Color(0xFFF1F3F8),
      error: const Color(0xFFE3646F),
      surface: const Color(0xFF0A0B0F),
      onSurface: const Color(0xFFF1F3F8),
      onSurfaceVariant: const Color(0xFF9AA1B0),
      surfaceContainerLowest: const Color(0xFF0A0B0F),
      surfaceContainerLow: const Color(0xFF121418),
      surfaceContainer: const Color(0xFF17191E),
      surfaceContainerHigh: const Color(0xFF1C1F26),
      surfaceContainerHighest: const Color(0xFF242833),
      outline: const Color(0xFF4A5060),
      outlineVariant: const Color(0xFF2A2D35),
    );""",
    regex=True,
)
ersetze(
    "lib/config/themes.dart",
    "      dividerColor: dividerColor,\n",
    """      dividerColor: dividerColor,
      fontFamily: 'Nunito',
      scaffoldBackgroundColor: colorScheme.surface,
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        elevation: 0,
        extendedTextStyle: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF34507F), width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainer,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0x66D9A650)),
        ),
      ),
""",
)
# Fremde Sprechblasen: dunkle Karte statt Pastell
ersetze(
    "lib/config/themes.dart",
    r"Color get secondaryBubbleColor => HSLColor\.fromColor\(.*?\.toColor\(\);",
    "Color get secondaryBubbleColor => colorScheme.surfaceContainerHigh;",
    regex=True,
)

# 3) Chatliste: jede Unterhaltung als Karte mit goldener Oberkante
ersetze(
    "lib/pages/chat_list/chat_list_item.dart",
    """    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Material(
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        clipBehavior: Clip.hardEdge,
        color: backgroundColor,
""",
    """    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Container(
        padding: const EdgeInsets.only(top: 1.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppConfig.borderRadius),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.22],
            colors: [const Color(0xD9D9A650), theme.colorScheme.surfaceContainer],
          ),
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.dark
                  ? const Color(0x73000000)
                  : const Color(0x1F000000),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Material(
        borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        clipBehavior: Clip.hardEdge,
        color: backgroundColor ?? theme.colorScheme.surfaceContainer,
""",
)
ersetze(
    "lib/pages/chat_list/chat_list_item.dart",
    r"\n        \),\n      \),\n    \);\n  \}\n\}\s*$",
    "\n        ),\n      ),\n      ),\n    );\n  }\n}\n",
    regex=True,
)

# 4) Suchfeld als dunkle Karte
ersetze(
    "lib/pages/chat_list/chat_list_header.dart",
    "fillColor: theme.colorScheme.secondaryContainer,",
    "fillColor: theme.colorScheme.surfaceContainer,",
)

# 5) Spendenlink -> Hilfeseite (auch im Quellcode)
ersetze(
    "lib/pages/chat_list/client_chooser_button.dart",
    "https://ko-fi.com/post/How-can-I-support-FluffyChat-J2G325WE6I",
    "https://whatsup-privat.github.io/hilfe/",
)
print("Design eingesetzt.")

# 6) Benachrichtigungen: Geraet beim Server anmelden
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_push.dart",
            src / "lib" / "utils" / "whatsup_push.dart")
ersetze(
    "lib/pages/chat_list/chat_list.dart",
    "import '../../widgets/matrix.dart';\n",
    "import '../../widgets/matrix.dart';\nimport '../../utils/whatsup_push.dart';\n"
    "import '../../utils/whatsup_admin.dart';\n",
)
ersetze(
    "lib/pages/chat_list/chat_list.dart",
    "  ).client.rooms.where(getRoomFilterByActiveFilter(activeFilter)).toList();\n",
    "  ).client.rooms\n"
    "      .where((r) => !WhatsUpAdmin.hideInList(context, r))\n"
    "      .where(getRoomFilterByActiveFilter(activeFilter)).toList();\n",
)
ersetze(
    "lib/pages/chat_list/chat_list.dart",
    "        Matrix.of(context).backgroundPush?.setupPush(context);\n",
    "        Matrix.of(context).backgroundPush?.setupPush(context);\n"
    "        WhatsUpPush.start(Matrix.of(context).client);\n"
    "        WhatsUpAdmin.joinDirectory(Matrix.of(context).client);\n"
    "        WhatsUpAdmin.openChatFromLink(context);\n"
    "        WhatsUpAdmin.applyPresence(Matrix.of(context).client);\n",
)
print("Push-Anmeldung eingesetzt.")

# 7) Technik nur im Admin-Modus (PIN), einfache Schalter fuer den Admin
import os as _os
(src / "lib" / "utils" / "whatsup_version.dart").write_text(
    "const String buildVersion = '%s';\n" % (_os.environ.get("GITHUB_SHA", "dev")[:7]))
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_admin.dart",
            src / "lib" / "utils" / "whatsup_admin.dart")
nv = "lib/pages/settings_notifications/settings_notifications_view.dart"
ersetze(nv, "import '../../widgets/matrix.dart';\n",
        "import '../../widgets/matrix.dart';\nimport '../../utils/whatsup_admin.dart';\n")
ersetze(nv, "                          subtitle: Text.rich(",
        "                          subtitle: !WhatsUpAdmin.isAdminMode(context) ? null : Text.rich(")
ersetze(nv, "                  ListTile(\n                    title: Text(\n                      L10n.of(context).devices,",
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  ListTile(\n                    title: Text(\n                      L10n.of(context).devices,")
ersetze(nv, "                  FutureBuilder<List<Pusher>?>(",
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  FutureBuilder<List<Pusher>?>(")
sv = "lib/pages/settings/settings_view.dart"
ersetze(sv, "import 'package:fluffychat/widgets/matrix.dart';\n",
        "import 'package:fluffychat/widgets/matrix.dart';\nimport 'package:fluffychat/utils/whatsup_admin.dart';\n")
ersetze(sv, "            ListTile(\n              leading: const Icon(Icons.dns_outlined),",
        "            WhatsUpAdmin.settingsTile(context),\n            WhatsUpAdmin.versionTile(),\n            if (WhatsUpAdmin.showOriginal)\n            ListTile(\n              leading: const Icon(Icons.dns_outlined),")
print("Admin-Modus eingesetzt.")

# 8) WhatsUp-Logo statt FluffyChat-Maskottchen, eigener Untertitel
logo = pathlib.Path(__file__).resolve().parent.parent / "branding" / "logo_mini.png"
for name in ("logo_mini.png", "logo_mono_mini.png"):
    shutil.copy(logo, src / "assets" / "logo" / "mini" / name)
ersetze("lib/l10n/intl_de.arb", '"appSubtitle": "Sichere [matrix]-Kommunikation"',
        '"appSubtitle": "Privat und verschlüsselt chatten"')
ersetze("lib/l10n/intl_en.arb", '"appSubtitle": "Secure [matrix] Communication"',
        '"appSubtitle": "Private, encrypted chat"')
print("Logo und Untertitel ersetzt.")

# 9) Umfrage-Regeln auf Deutsch, Firebase-Hinweis (nur fuer Android-Apps) weg
ersetze(
    "lib/pages/settings_notifications/push_rule_extensions.dart",
    "      default:\n        return ruleId.split('.').last",
    "      default:\n"
    "        final whatsupName = {\n"
    "          'poll_start_one_to_one': 'Umfrage im Einzelchat',\n"
    "          'poll_start': 'Umfrage in Gruppe',\n"
    "          'poll_end_one_to_one': 'Umfrage beendet (Einzelchat)',\n"
    "          'poll_end': 'Umfrage beendet (Gruppe)',\n"
    "          'poll_response': 'Antwort auf Umfrage',\n"
    "        }[ruleId.split('.').last];\n"
    "        if (whatsupName != null) return whatsupName;\n"
    "        return ruleId.split('.').last",
)
ersetze(
    "lib/pages/settings_notifications/settings_notifications_view.dart",
    "                  if (pushService?.firebaseEnabled != true)\n                    ListTile(\n                      title: Text(L10n.of(context).buildDoesNotSupportFirebase),",
    "                  if (pushService?.firebaseEnabled != true && !kIsWeb)\n                    ListTile(\n                      title: Text(L10n.of(context).buildDoesNotSupportFirebase),",
)
if "package:flutter/foundation.dart" not in (src / "lib/pages/settings_notifications/settings_notifications_view.dart").read_text():
    ersetze(
        "lib/pages/settings_notifications/settings_notifications_view.dart",
        "import 'package:fluffychat/utils/whatsup_admin.dart';\n",
        "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport 'package:flutter/foundation.dart' show kIsWeb;\n",
    )
print("Umfrage-Texte und Firebase-Hinweis angepasst.")

# 10) Kleiner Hinweis auf der Anmeldeseite: App auf den Home-Bildschirm legen
ersetze(
    "lib/pages/intro/intro_page.dart",
    "import 'package:url_launcher/url_launcher_string.dart';\n",
    "import 'package:url_launcher/url_launcher_string.dart';\n"
    "import 'package:universal_html/html.dart' as whatsup_html;\n",
)
ersetze(
    "lib/pages/intro/intro_page.dart",
    "                          const SizedBox(height: 36),\n",
    "                          if (!whatsup_html.window\n"
    "                              .matchMedia('(display-mode: standalone)')\n"
    "                              .matches)\n"
    "                            Padding(\n"
    "                              padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),\n"
    "                              child: Text(\n"
    "                                'Tipp: Als App auf den Home-Bildschirm legen\\n'\n"
    "                                'iPhone: in Safari Teilen-Symbol, dann „Zum Home-Bildschirm“\\n'\n"
    "                                'Android: in Chrome Menü (⋮), dann „App installieren“',\n"
    "                                textAlign: TextAlign.center,\n"
    "                                style: TextStyle(\n"
    "                                  fontSize: 12,\n"
    "                                  height: 1.5,\n"
    "                                  color: theme.colorScheme.onSurfaceVariant,\n"
    "                                ),\n"
    "                              ),\n"
    "                            ),\n"
    "                          const SizedBox(height: 36),\n",
)
print("Home-Bildschirm-Hinweis eingesetzt.")

# 11) "Freunde einladen": eigener deutscher Text mit WhatsUp-Einladungslink statt matrix.to
ersetze(
    "lib/utils/fluffy_share.dart",
    "    await FluffyShare.share(\n      l10n.inviteText(\n        ownProfile.displayName ?? client.userID!,\n        'https://matrix.to/#/${client.userID}?client=im.fluffychat',\n      ),\n      context,\n    );\n",
    "    final whatsupName = ownProfile.displayName ?? client.userID!;\n"
    "    final whatsupEinmal = WhatsUpAdmin.isAdmin(context)\n"
    "        ? await WhatsUpAdmin.einmalCode(client)\n"
    "        : null;\n"
    "    if (!context.mounted) return;\n"
    "    if (whatsupEinmal == null && WhatsUpAdmin.isAdmin(context)) {\n"
    "      ScaffoldMessenger.of(context).showSnackBar(SnackBar(duration: const Duration(seconds: 8), content: Text('Einmal-Code ging nicht (${WhatsUpAdmin.einmalFehler}). Der Link nutzt den Dauer-Code.')));\n"
    "    }\n"
    "    final whatsupCode = whatsupEinmal ??\n"
    "        (WhatsUpAdmin.isAdmin(context) ? await WhatsUpAdmin.inviteCode(context) : null);\n"    "    if (WhatsUpAdmin.isAdmin(context) && whatsupCode == null) return;\n"
    "    if (!context.mounted) return;\n"
    "    final whatsupText = whatsupCode != null\n"
    "        ? '$whatsupName lädt dich zu WhatsUp ein, dem privaten, verschlüsselten Messenger.\\n\\n'\n"
    "            'Neu hier? Öffne diesen Link und lege dein Konto an (gilt nur für dich, einmal, 7 Tage):\\n'\n"
    "            'https://whatsup-privat.github.io/einladung/?code=$whatsupCode&von=${Uri.encodeComponent(client.userID!)}\\n\\n'\n"
    "            'Schon dabei? Dann hier direkt zum Chat mit mir:\\n${WhatsUpAdmin.chatLink(client.userID!)}'\n"
    "        : '$whatsupName möchte mit dir auf WhatsUp schreiben.\\n\\n'\n"
    "            'Hier direkt zum Chat mit mir:\\n${WhatsUpAdmin.chatLink(client.userID!)}';\n"
    "    await FluffyShare.share(whatsupText, context);\n"
)
ersetze(
    "lib/utils/fluffy_share.dart",
    "import '../widgets/matrix.dart';\n",
    "import '../widgets/matrix.dart';\nimport 'whatsup_admin.dart';\n",
)
print("Einladungstext ersetzt.")

# 12) Wiederherstellung verstaendlicher: technisches "Dehydrated Device" ausblenden, Texte klarer
ersetze(
    "lib/pages/bootstrap/widgets/restore_bootstrap_view.dart",
    "            .toList() ??\n        [];\n    return ListView(",
    "            .where((d) => !'${d.title}'.contains('Dehydrated'))\n"
    "            .toList() ??\n        [];\n    return ListView(",
)
ersetze(
    "lib/l10n/intl_de.arb",
    '"passphraseOrKey": "Passwort oder Wiederherstellungsschlüssel"',
    '"passphraseOrKey": "Sicherungs-Passwort (nicht Login)"',
)
ersetze(
    "lib/l10n/intl_de.arb",
    '"wrongRecoveryKey": "Entschuldigung ... das scheint nicht der richtige Wiederherstellungsschlüssel zu sein."',
    '"wrongRecoveryKey": "Das passt nicht. Gemeint ist das Sicherungs-Passwort vom ersten Einrichten oder der lange Wiederherstellungsschlüssel, nicht dein Login-Passwort."',
)
print("Wiederherstellung vereinfacht.")

# 13) Keine Sicherungs-Abfragen mehr (wie Signal); Original nur noch ueber ?reset=true
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_backup.dart",
            src / "lib" / "utils" / "whatsup_backup.dart")
ersetze(
    "lib/config/routes.dart",
    "        BootstrapPage(reset: state.uri.queryParameters['reset'] == 'true'),\n",
    "        state.uri.queryParameters['reset'] == 'true'\n"
    "            ? BootstrapPage(reset: true)\n"
    "            : const WhatsUpAutoBackup(),\n",
)
_r = src / "lib/config/routes.dart"
_t = _r.read_text()
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_backup.dart';\nimport ", 1)
_r.write_text(_t)
print("Automatische Verschluesselungs-Einrichtung eingesetzt.")

# 14) Feine Karbon-Struktur nur auf den Karten (wie sQueeze)
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "branding" / "carbon.png",
            src / "assets" / "whatsup_carbon.png")
# Karbon als Hintergrund der Karte (Ink), damit Bilder und Texte darueber frei bleiben
ersetze(
    "lib/pages/chat_list/chat_list_item.dart",
    "        child: FutureBuilder(\n          future: room.name.isEmpty ? room.loadHeroUsers() : null,\n",
    "        child: Ink(\n"
    "        decoration: const BoxDecoration(\n"
    "          image: DecorationImage(\n"
    "            image: AssetImage('assets/whatsup_carbon.png'),\n"
    "            repeat: ImageRepeat.repeat,\n"
    "            scale: 2,\n"
    "          ),\n"
    "        ),\n"
    "        child: FutureBuilder(\n          future: room.name.isEmpty ? room.loadHeroUsers() : null,\n",
)
ersetze(
    "lib/pages/chat_list/chat_list_item.dart",
    "      ),\n      ),\n    );\n  }\n}",
    "      ),\n      ),\n      ),\n    );\n  }\n}",
)
print("Karbon-Struktur auf Karten eingesetzt.")

# 15) Roten Hinweis "Eines deiner Geraete ist nicht verifiziert" abschalten (passt nicht zum Signal-Weg)
ersetze(
    "lib/pages/chat_list/chat_list.dart",
    "    if (client.userDeviceKeys[client.userID!]?.deviceKeys.values.any(\n",
    "    if (WhatsUpAdmin.showOriginal &&\n        client.userDeviceKeys[client.userID!]!.deviceKeys.values.any(\n",
)
print("Geraete-Warnung abgeschaltet.")

# 16) Sicherheit: Technik (Schluessel teilen, Schluessel, Dehydrieren) nur im Admin-Modus
sv = "lib/pages/settings_security/settings_security_view.dart"
ersetze(sv, "import 'package:fluffychat/widgets/matrix.dart';\n",
        "import 'package:fluffychat/widgets/matrix.dart';\nimport 'package:fluffychat/utils/whatsup_admin.dart';\n")
ersetze(sv, "                  Divider(color: theme.dividerColor),\n                  ListTile(\n                    title: Text(\n                      L10n.of(context).shareKeysWith,",
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  Divider(color: theme.dividerColor),\n"
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  ListTile(\n                    title: Text(\n                      L10n.of(context).shareKeysWith,")
ersetze(sv, "                  ListTile(\n                    title: Material(",
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  ListTile(\n                    title: Material(")
ersetze(sv, "                  if (publicMasterKey != null)\n",
        "                  if (publicMasterKey != null && WhatsUpAdmin.isAdminMode(context))\n")
ersetze(sv, "                  ListTile(\n                    title: Text(L10n.of(context).deviceIdentityKey),",
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  ListTile(\n                    title: Text(L10n.of(context).deviceIdentityKey),")
ersetze(sv, "                  ListTile(\n                    iconColor: Colors.orange,",
        "                  if (WhatsUpAdmin.isAdminMode(context))\n                  ListTile(\n                    iconColor: Colors.orange,")

# 17) "?" oben rechts in den Einstellungen -> passende Stelle der Hilfe
for datei, titel, abschnitt in [
    ("lib/pages/settings/settings_view.dart", "settings", "einstellungen"),
    ("lib/pages/settings_security/settings_security_view.dart", "security", "sicherheit"),
    ("lib/pages/settings_notifications/settings_notifications_view.dart", "notifications", "benachrichtigungen"),
]:
    t = (src / datei).read_text()
    if "whatsup_admin.dart" not in t:
        t = t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    alt = "        title: Text(L10n.of(context).%s),\n" % titel
    if t.count(alt) != 1:
        sys.exit("Hilfe-Knopf: Anker nicht gefunden in " + datei)
    t = t.replace(alt, alt + "        actions: [WhatsUpAdmin.helpButton('%s')],\n" % abschnitt)
    (src / datei).write_text(t)
print("Hilfe-Knoepfe und Sicherheits-Ansicht angepasst.")

# 18) Benachrichtigungen: fuer alle nur einfache Schalter mit Erklaerung
ersetze(nv, "                    for (final category in pushCategories) ...[\n",
        "                    for (final category in pushCategories.where((c) => c.rules.any((r) => WhatsUpAdmin.showRule(context, r.ruleId)))) ...[\n")
ersetze(nv, "                      for (final rule in category.rules)\n",
        "                      for (final rule in category.rules.where((r) => WhatsUpAdmin.showRule(context, r.ruleId)))\n")
ersetze(nv, "                          title: Text(rule.getPushRuleName(L10n.of(context))),\n",
        "                          title: Text(WhatsUpAdmin.ruleTitle(context, rule.ruleId) ?? rule.getPushRuleName(L10n.of(context))),\n")
ersetze(nv, "subtitle: !WhatsUpAdmin.isAdminMode(context) ? null : Text.rich(",
        "subtitle: !WhatsUpAdmin.isAdminMode(context) ? Text(WhatsUpAdmin.ruleHelp(rule.ruleId)) : Text.rich(")

# 19) Einstellungen: Chat-Backup-Schalter nur im Admin-Modus (laeuft automatisch)
ersetze("lib/pages/settings/settings_view.dart",
        "            SwitchListTile.adaptive(\n              controlAffinity: ListTileControlAffinity.trailing,\n              value: controller.cryptoIdentityConnected == true,",
        "            if (WhatsUpAdmin.isAdminMode(context))\n            SwitchListTile.adaptive(\n              controlAffinity: ListTileControlAffinity.trailing,\n              value: controller.cryptoIdentityConnected == true,")

# 20) Suche: Server-Wahl und oeffentliche Raeume nur im Admin-Modus
ch = "lib/pages/chat_list/chat_list_header.dart"
ersetze(ch, "import '../../widgets/matrix.dart';\n",
        "import '../../widgets/matrix.dart';\nimport '../../utils/whatsup_admin.dart';\n")
ersetze(ch, "                        : TextButton.icon(\n                            onPressed: controller.setServer,",
        "                        : !WhatsUpAdmin.isAdminMode(context)\n                        ? const SizedBox.shrink()\n                        : TextButton.icon(\n                            onPressed: controller.setServer,")
cb = "lib/pages/chat_list/chat_list_body.dart"
ersetze(cb, "import '../../widgets/matrix.dart';\n",
        "import '../../widgets/matrix.dart';\nimport '../../utils/whatsup_admin.dart';\n")
ersetze(cb, "                if (controller.isSearchMode) ...[\n                  SearchTitle(\n                    title: L10n.of(context).publicRooms,",
        "                if (controller.isSearchMode) ...[\n                  if (WhatsUpAdmin.isAdminMode(context)) ...[\n                  SearchTitle(\n                    title: L10n.of(context).publicRooms,")
ersetze(cb, "                  PublicRoomsHorizontalList(publicRooms: publicSpaces),\n",
        "                  PublicRoomsHorizontalList(publicRooms: publicSpaces),\n                  ],\n")
print("Einfache Ansicht fuer alle eingesetzt.")

# 21) Dateiauswahl im Browser zuverlaessig (iPhone: Fotos fuer Profilbild, Chats, Gruppen)
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_files.dart",
            src / "lib" / "utils" / "whatsup_files.dart")
fs = "lib/utils/file_selector.dart"
ersetze(fs, "import 'package:flutter/widgets.dart';\n",
        "import 'package:flutter/widgets.dart';\nimport 'package:flutter/foundation.dart' show kIsWeb;\nimport 'package:fluffychat/utils/whatsup_files.dart';\n")
ersetze(fs, "  bool allowMultiple = false,\n}) async {\n",
        "  bool allowMultiple = false,\n}) async {\n  if (kIsWeb) return whatsupPickFiles(type, allowMultiple);\n")
print("Dateiauswahl fuer iPhone repariert.")

# 22) Neuer Chat: einfacher Name ("isa_mo" oder "@isa_mo") findet die Person auf unserem Server
ersetze(
    "lib/pages/new_private_chat/new_private_chat.dart",
    "    final profiles = result.results;\n",
    "    final profiles = result.results;\n"
    "    final whatsupName = searchTerm.trim().toLowerCase().replaceFirst('@', '');\n"
    "    final whatsupDomain = Matrix.of(context).client.userID?.split(':').last;\n"
    "    if (whatsupDomain != null &&\n"
    "        RegExp(r'^[a-z0-9._=\\-/]+$').hasMatch(whatsupName)) {\n"
    "      final whatsupId = '@$whatsupName:$whatsupDomain';\n"
    "      if (!profiles.any((p) => p.userId == whatsupId)) {\n"
    "        try {\n"
    "          final p = await Matrix.of(context).client.getUserProfile(whatsupId);\n"
    "          profiles.insert(0, Profile(userId: whatsupId, displayName: p.displayname, avatarUrl: p.avatarUrl));\n"
    "        } catch (_) {}\n"
    "      }\n"
    "    }\n"
    "    // Alle, die WhatsUp nutzen, stehen im unsichtbaren Verzeichnis-Raum: dort per Name suchen\n"
    "    final whatsupTerm = searchTerm.trim().toLowerCase();\n"
    "    for (final dir in Matrix.of(context).client.rooms.where((r) => WhatsUpAdmin.isAdmin(context) && r.canonicalAlias.startsWith('#alle:'))) {\n"
    "      try {\n"
    "        final members = await dir.requestParticipants();\n"
    "        for (final m in members) {\n"
    "          if (m.id == Matrix.of(context).client.userID) continue;\n"
    "          final name = (m.displayName ?? '').toLowerCase();\n"
    "          if (!name.contains(whatsupTerm) && !m.id.toLowerCase().contains(whatsupTerm)) continue;\n"
    "          if (profiles.any((p) => p.userId == m.id)) continue;\n"
    "          profiles.add(Profile(userId: m.id, displayName: m.displayName, avatarUrl: m.avatarUrl));\n"
    "        }\n"
    "      } catch (_) {}\n"
    "    }\n"
    "    // Keine Fremden: nur Leute, mit denen man schon schreibt (oder genauer Benutzername)\n"
    "    if (!WhatsUpAdmin.isAdmin(context)) {\n"
    "      profiles.removeWhere((p) => !WhatsUpAdmin.bekannt(Matrix.of(context).client, p.userId) && p.userId.split(':').first.substring(1) != whatsupName);\n"
    "    }\n",
)
print("Personen-Suche per einfachem Namen eingesetzt.")

# 23) Kein Flutter-Service-Worker: der hielt alte Versionen auf dem iPhone fest
ersetze(
    "web/index.html",
    "        serviceWorker: {\n          serviceWorkerVersion: {{flutter_service_worker_version}},\n        },\n",
    "",
)
print("Flutter-Service-Worker abgeschaltet.")

# 24) Kein "Schluessel bestaetigen"-Dialog und kein "unbestaetigte Geraete"-Hinweis (wie Signal: still vertrauen)
ersetze(
    "lib/pages/chat/trust_user_key_dialog.dart",
    "  if (users.isEmpty) return true;\n",
    "  if (users.isEmpty) return true;\n"
    "  for (final user in users) {\n"
    "    room.client.userDeviceKeys[user.id]?.masterKey?.trustOnFirstUse();\n"
    "  }\n"
    "  if (users.isNotEmpty) return true;\n",
)
ersetze(
    "lib/pages/chat/encryption_info.dart",
    "    if (!room.encrypted) return 0;\n",
    "    if (!room.encrypted || room.encrypted) return 0;\n",
)
print("Vertrauens-Dialoge abgeschaltet.")

# 25) Chats: "hat das Profilbild/den Namen geaendert" nicht anzeigen
ersetze(
    "lib/utils/matrix_sdk_extensions/filtered_timeline_extension.dart",
    "      type.startsWith('m.key.verification.');\n",
    "      type.startsWith('m.key.verification.') ||\n"
    "      (type == EventTypes.RoomMember &&\n"
    "          prevContent != null &&\n"
    "          prevContent!['membership'] == content['membership']);\n",
)
print("Profil-Aenderungen im Chat ausgeblendet.")

# 26) Im Browser keine zweite Benachrichtigung von FluffyChat (unser Push-Dienst meldet schon, mit Namen)
ersetze(
    "lib/widgets/local_notifications_extension.dart",
    "    final l10n = L10n.of(context);\n    final roomId = event.room.id;\n",
    "    if (kIsWeb) return;\n    final l10n = L10n.of(context);\n    final roomId = event.room.id;\n",
)
print("Doppelte Benachrichtigung abgeschaltet.")

# 27) Online-Status abschaltbar, Haken bei eigenen Nachrichten (gruen = gelesen)
ersetze("lib/widgets/matrix.dart",
        "      client.syncPresence = state == AppLifecycleState.resumed\n          ? null\n          : PresenceType.unavailable;\n",
        "      client.syncPresence = WhatsUpAdmin.hidden\n          ? PresenceType.offline\n          : state == AppLifecycleState.resumed\n          ? null\n          : PresenceType.unavailable;\n")
_m = src / "lib/widgets/matrix.dart"
_t = _m.read_text()
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
_m.write_text(_t)
ersetze("lib/pages/settings_security/settings_security_view.dart",
        "                  SettingsSwitchListTile.adaptive(\n                    title: L10n.of(context).sendTypingNotifications,",
        "                  WhatsUpAdmin.faceIdTile(context),\n                  WhatsUpAdmin.onlineTile(context),\n                  SettingsSwitchListTile.adaptive(\n                    title: L10n.of(context).sendTypingNotifications,")
ersetze("lib/pages/chat/events/message.dart",
        "                                if (isEdited) ...[\n",
        "                                if (ownMessage && event.status.isSent)\n"
        "                                  WhatsUpAdmin.ticks(context, event),\n"
        "                                if (isEdited) ...[\n")
_m = src / "lib/pages/chat/events/message.dart"
_t = _m.read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    _m.write_text(_t)
print("Online-Status-Schalter und Haken eingesetzt.")

# 28) Sprachnachrichten auch im Browser (Mikrofon-Knopf)
ersetze("lib/utils/platform_infos.dart",
        "  static bool get platformCanRecord => (isMobile || isMacOS);\n",
        "  static bool get platformCanRecord => (kIsWeb || isMobile || isMacOS);\n")
print("Sprachnachrichten im Browser aktiviert.")
ersetze("lib/pages/chat/chat_input_row.dart",
        "                              onPressed: hovered\n                                  ? () => recordingViewModel.startRecording(",
        "                              onPressed: hovered || PlatformInfos.isWeb\n                                  ? () => recordingViewModel.startRecording(")

# 29) Anrufe: eigener Anruf-Server (LiveKit auf PatsBot), Ende-zu-Ende verschluesselt
ersetze("lib/utils/matrix_live_kit_calls/matrix_live_kit_call.dart",
        "  Future<List<String>> getLiveKitServiceUrls() async {\n    final wellKnown = await getWellknown();\n",
        "  Future<List<String>> getLiveKitServiceUrls() async =>\n"
        "      const ['https://call.5-75-152-158.sslip.io'];\n\n"
        "  // ignore: unused_element\n"
        "  Future<List<String>> _originalLiveKitServiceUrls() async {\n    final wellKnown = await getWellknown();\n")
print("Anruf-Server eingetragen.")

# 30) "Neuer Chat"-Knopf: kleiner, Karbon-Look mit Goldkante wie die Chat-Karten
(src / "lib/pages/chat_list/start_chat_fab.dart").write_text('''// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class StartChatFab extends StatelessWidget {
  final bool extended;
  const StartChatFab({this.extended = false, super.key});

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(22));
    return Hero(
      tag: 'start_chat_fab',
      child: Container(
        padding: const EdgeInsets.only(top: 1.5),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.35],
            colors: [const Color(0xD9D9A650), Theme.of(context).colorScheme.surfaceContainer],
          ),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0x73000000)
                  : const Color(0x1F000000),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: radius,
          clipBehavior: Clip.hardEdge,
          child: Ink(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/whatsup_carbon.png'),
                repeat: ImageRepeat.repeat,
                scale: 2,
              ),
            ),
            child: InkWell(
              onTap: () => context.go('/rooms/newprivatechat'),
              child: SizedBox(
                height: 42,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: extended ? 16 : 11),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_square, size: 19, color: Theme.of(context).colorScheme.secondary),
                      AnimatedSize(
                        alignment: Alignment.centerLeft,
                        duration: FluffyThemes.animationDuration,
                        curve: FluffyThemes.animationCurve,
                        child: extended
                            ? Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Text(
                                  L10n.of(context).newChat,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
''')
print("Neuer-Chat-Knopf im Karbon-Look.")

# 31) Einladen im Browser: Teilen-Menue des Handys (WhatsApp, Nachrichten, Mail ...)
ersetze("lib/utils/fluffy_share.dart",
        "    if (PlatformInfos.isMobile && !copyOnly) {\n",
        "    if (PlatformInfos.isWeb && !copyOnly) {\n"
        "      try {\n"
        "        await SharePlus.instance.share(ShareParams(text: text, mailToFallbackEnabled: false));\n"
        "        return;\n"
        "      } catch (_) {}\n"
        "      // Safari erlaubt Teilen nur direkt nach einem Tipp: zweiter Tipp im Dialog\n"
        "      if (!context.mounted) return;\n"
        "      await showDialog<void>(\n"
        "        context: context,\n"
        "        builder: (c) => AlertDialog(\n"
        "          title: const Text('Einladung verschicken'),\n"
        "          content: const Text(\n"
        "            'Tippe auf Teilen und wähle WhatsApp, Nachrichten, Mail oder einen Kontakt.',\n"
        "          ),\n"
        "          actions: [\n"
        "            TextButton(\n"
        "              onPressed: () async {\n"
        "                await Clipboard.setData(ClipboardData(text: text));\n"
        "                if (c.mounted) Navigator.of(c).pop();\n"
        "                scaffoldMessenger.showSnackBar(\n"
        "                  SnackBar(content: Text(l10n.copiedToClipboard)),\n"
        "                );\n"
        "              },\n"
        "              child: const Text('Kopieren'),\n"
        "            ),\n"
        "            FilledButton(\n"
        "              onPressed: () async {\n"
        "                try {\n"
        "                  await SharePlus.instance.share(ShareParams(text: text, mailToFallbackEnabled: false));\n"
        "                } catch (_) {\n"
        "                  await Clipboard.setData(ClipboardData(text: text));\n"
        "                }\n"
        "                if (c.mounted) Navigator.of(c).pop();\n"
        "              },\n"
        "              child: const Text('Teilen'),\n"
        "            ),\n"
        "          ],\n"
        "        ),\n"
        "      );\n"
        "      return;\n"
        "    }\n"
        "    if (PlatformInfos.isMobile && !copyOnly) {\n")
print("Teilen-Menue im Browser eingesetzt.")

# 32) Anruf-Seite: X zum Schliessen oben links, Beta-Hinweis durch kurze Anleitung ersetzt
ersetze("lib/pages/call/call_page.dart",
        "                leading: viewModel.startTime == null\n                    ? null\n",
        "                leading: viewModel.startTime == null\n"
        "                    ? IconButton(\n"
        "                        icon: const Icon(Icons.close),\n"
        "                        tooltip: 'Schließen',\n"
        "                        onPressed: () => viewModel.close(context),\n"
        "                      )\n")
ersetze("lib/pages/call/call_page.dart",
        "                                    L10n.of(context).videoCallsBetaWarning,\n",
        "                                    'Tippe auf „Anrufen“. Zurück mit ✕ oben links oder dem roten Knopf.',\n")
print("Anruf-Seite: X und Anleitung.")

# 33) Anruf: Handys der Angerufenen ueber den WhatsUp-Push-Dienst klingeln lassen
_k = "lib/utils/matrix_live_kit_calls/matrix_live_kit_call.dart"
ersetze(_k,
        "        await sendRtcNotification(type: .ring, userIds: [dmUserId]);\n",
        "        await sendRtcNotification(type: .ring, userIds: [dmUserId]);\n"
        "        unawaited(WhatsUpPush.ring(this, [dmUserId], video: intent == .video));\n")
ersetze(_k,
        "        await sendRtcNotification(type: .notification, mentionRoom: true);\n",
        "        await sendRtcNotification(type: .notification, mentionRoom: true);\n"
        "        unawaited(\n"
        "          WhatsUpPush.ring(\n"
        "            this,\n"
        "            getParticipants().map((m) => m.id).toList(),\n"
        "            video: intent == .video,\n"
        "          ),\n"
        "        );\n")
_m = src / _k
_t = _m.read_text()
_t = _t.replace("import 'dart:convert';\n", "import 'dart:async';\nimport 'dart:convert';\n\nimport 'package:fluffychat/utils/whatsup_push.dart';\n", 1)
_m.write_text(_t)
print("Anruf-Klingeln eingesetzt.")

# 34) Selbstloeschende Nachrichten, Fotos ins Album sichern, Bilder immer in HD
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_verschwinden.dart",
            src / "lib" / "utils" / "whatsup_verschwinden.dart")
_d = "lib/pages/chat_details/chat_details_view.dart"
ersetze(_d,
        "                        if (!room.isDirectChat) ...[\n                          Divider(color: theme.dividerColor),\n",
        "                        WhatsUpVerschwinden.tile(context, room),\n"
        "                        if (!room.isDirectChat) ...[\n                          Divider(color: theme.dividerColor),\n")
_m = src / _d
_t = _m.read_text()
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_verschwinden.dart';\nimport ", 1)
_m.write_text(_t)

_f = "lib/utils/matrix_sdk_extensions/filtered_timeline_extension.dart"
ersetze(_f,
        "      !isKnownHiddenStates &&\n",
        "      !isKnownHiddenStates &&\n"
        "      // WhatsUp: abgelaufene und (bei selbstloeschenden Chats) geloeschte Nachrichten ausblenden\n"
        "      !WhatsUpVerschwinden.abgelaufen(this) &&\n"
        "      !(redacted && WhatsUpVerschwinden.aktiv(room)) &&\n"
        "      type != WhatsUpVerschwinden.typ &&\n")
_m = src / _f
_t = _m.read_text()
_t = _t.replace("import 'package:matrix/matrix.dart';\n", "import 'package:fluffychat/utils/whatsup_verschwinden.dart';\nimport 'package:matrix/matrix.dart';\n", 1)
_m.write_text(_t)

ersetze("lib/pages/chat_list/chat_list.dart",
        "        WhatsUpPush.start(Matrix.of(context).client);\n",
        "        WhatsUpPush.start(Matrix.of(context).client);\n"
        "        WhatsUpVerschwinden.start(Matrix.of(context).client);\n")
_m = src / "lib/pages/chat_list/chat_list.dart"
_t = _m.read_text()
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_verschwinden.dart';\nimport ", 1)
_m.write_text(_t)

# Bilder und Videos immer in Originalqualitaet (HD) senden
ersetze("lib/pages/chat/send_file_dialog.dart", "  bool compress = true;\n", "  bool compress = false;\n")

# Speichern im Browser: Teilen-Menue des Handys (dort "Bild sichern" / "Video sichern")
_s = "lib/utils/matrix_sdk_extensions/matrix_file_extension.dart"
ersetze(_s,
        "  Future<void> save(BuildContext context) async {\n",
        "  Future<void> save(BuildContext context) async {\n"
        "    if (kIsWeb &&\n"
        "        (mimeType.startsWith('image/') || mimeType.startsWith('video/') ||\n"
        "            this is MatrixImageFile || this is MatrixVideoFile)) {\n"
        "      final datei = XFile.fromData(bytes, name: name, mimeType: mimeType);\n"
        "      Future<void> teilen() => SharePlus.instance.share(\n"
        "        ShareParams(\n"
        "          files: [datei],\n"
        "          downloadFallbackEnabled: false,\n"
        "          mailToFallbackEnabled: false,\n"
        "        ),\n"
        "      );\n"
        "      try {\n"
        "        await teilen();\n"
        "        return;\n"
        "      } catch (_) {}\n"
        "      if (!context.mounted) return;\n"
        "      final video = mimeType.startsWith('video/') || this is MatrixVideoFile;\n"
        "      final ok = await showDialog<bool>(\n"
        "        context: context,\n"
        "        builder: (c) => AlertDialog(\n"
        "          title: Text(video ? 'Video sichern' : 'Bild sichern'),\n"
        "          content: Text(\n"
        "            'Tippe auf Sichern und dann im Menü auf „${video ? 'Video' : 'Bild'} sichern“. '\n"
        "            'Dann ist es in deinen Fotos.',\n"
        "          ),\n"
        "          actions: [\n"
        "            TextButton(\n"
        "              onPressed: () => Navigator.of(c).pop(false),\n"
        "              child: const Text('Als Datei'),\n"
        "            ),\n"
        "            FilledButton(\n"
        "              onPressed: () async {\n"
        "                var geklappt = true;\n"
        "                try {\n"
        "                  await teilen();\n"
        "                } catch (_) {\n"
        "                  geklappt = false;\n"
        "                }\n"
        "                if (c.mounted) Navigator.of(c).pop(geklappt);\n"
        "              },\n"
        "              child: const Text('Sichern'),\n"
        "            ),\n"
        "          ],\n"
        "        ),\n"
        "      );\n"
        "      if (ok == true || ok == null || !context.mounted) return;\n"
        "    }\n")
_m = src / _s
_t = _m.read_text()
_t = _t.replace("import 'package:file_picker/file_picker.dart';\n", "import 'package:file_picker/file_picker.dart';\nimport 'package:flutter/foundation.dart';\n", 1)
_m.write_text(_t)
print("Selbstloeschen, Album-Speichern und HD eingesetzt.")

# 35) Stil-Seite: Farbkreise ausblenden (feste WhatsUp-Farben), Hell/Dunkel bleibt
_v = "lib/pages/settings_style/settings_style_view.dart"
ersetze(_v,
        "            Divider(color: theme.dividerColor),\n            ListTile(\n              title: Text(\n                L10n.of(context).setColorTheme,\n",
        "            if (WhatsUpAdmin.showOriginal) ...[\n"
        "            Divider(color: theme.dividerColor),\n            ListTile(\n              title: Text(\n                L10n.of(context).setColorTheme,\n")
ersetze(_v,
        "            Divider(color: theme.dividerColor),\n            ListTile(\n              title: Text(\n                L10n.of(context).messagesStyle,\n",
        "            ],\n"
        "            Divider(color: theme.dividerColor),\n"
        "            ListTile(\n              title: Text(\n                L10n.of(context).messagesStyle,\n")
_m = src / _v
_t = _m.read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    _m.write_text(_t)
print("Stil-Seite vereinfacht.")

# 36) Standard ist Dunkel (nicht Handy-Einstellung), Hell waehlbar unter "Ändere Deinen Style"
ersetze("lib/widgets/theme_builder.dart",
        "  ThemeMode get themeMode => _themeMode ?? ThemeMode.system;\n",
        "  ThemeMode get themeMode => _themeMode ?? ThemeMode.dark;\n")
print("Helles Design verfuegbar.")

# 37) Hintergrund: Auswahl aus WhatsUp-Bildern oder eigenes Foto
_w = "lib/pages/settings_style/settings_style.dart"
ersetze(_w,
        "    final picked = await selectFiles(context, type: FileType.image);\n"
        "    final pickedFile = picked.firstOrNull;\n"
        "    if (pickedFile == null) return;\n"
        "    if (!mounted) return;\n",
        "    final wahl = await showModalBottomSheet<int>(\n"
        "      context: context,\n"
        "      isScrollControlled: true,\n"
        "      builder: (c) => SafeArea(\n"
        "        child: SizedBox(\n"
        "          height: MediaQuery.of(c).size.height * 0.75,\n"
        "          child: Column(\n"
        "            children: [\n"
        "              const ListTile(\n"
        "                title: Text('Hintergrund wählen', style: TextStyle(fontWeight: FontWeight.bold)),\n"
        "              ),\n"
        "              ListTile(\n"
        "                leading: const Icon(Icons.photo_library_outlined),\n"
        "                title: const Text('Eigenes Foto auswählen'),\n"
        "                onTap: () => Navigator.of(c).pop(0),\n"
        "              ),\n"
        "              Expanded(\n"
        "                child: GridView.builder(\n"
        "                  padding: const EdgeInsets.all(12),\n"
        "                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(\n"
        "                    crossAxisCount: 3,\n"
        "                    childAspectRatio: 9 / 16,\n"
        "                    mainAxisSpacing: 10,\n"
        "                    crossAxisSpacing: 10,\n"
        "                  ),\n"
        "                  itemCount: whatsupHintergruende,\n"
        "                  itemBuilder: (c2, i) => InkWell(\n"
        "                    borderRadius: BorderRadius.circular(14),\n"
        "                    onTap: () => Navigator.of(c).pop(i + 1),\n"
        "                    child: ClipRRect(\n"
        "                      borderRadius: BorderRadius.circular(14),\n"
        "                      child: Image.network(\n"
        "                        '/hintergruende/${i + 1}-klein.jpg',\n"
        "                        fit: BoxFit.cover,\n"
        "                      ),\n"
        "                    ),\n"
        "                  ),\n"
        "                ),\n"
        "              ),\n"
        "            ],\n"
        "          ),\n"
        "        ),\n"
        "      ),\n"
        "    );\n"
        "    if (wahl == null || !mounted) return;\n"
        "    if (wahl > 0) {\n"
        "      await showFutureLoadingDialog(\n"
        "        context: context,\n"
        "        future: () async {\n"
        "          final r = await client.httpClient.get(\n"
        "            Uri.base.resolve('/hintergruende/$wahl.jpg'),\n"
        "          );\n"
        "          final url = await client.uploadContent(\n"
        "            r.bodyBytes,\n"
        "            filename: 'hintergrund-$wahl.jpg',\n"
        "            contentType: 'image/jpeg',\n"
        "          );\n"
        "          await client.updateApplicationAccountConfig(\n"
        "            ApplicationAccountConfig(wallpaperUrl: url),\n"
        "          );\n"
        "        },\n"
        "      );\n"
        "      return;\n"
        "    }\n"
        "    final picked = await selectFiles(context, type: FileType.image);\n"
        "    final pickedFile = picked.firstOrNull;\n"
        "    if (pickedFile == null) return;\n"
        "    if (!mounted) return;\n")
_m = src / _w
_m.write_text(_m.read_text() + "\n// Anzahl der mitgelieferten WhatsUp-Hintergruende (/hintergruende/N.jpg)\nconst int whatsupHintergruende = __ANZAHL__;\n")
_anz = len(list((pathlib.Path(__file__).resolve().parent.parent / "hintergruende").glob("*-klein.jpg")))
_m.write_text(_m.read_text().replace("__ANZAHL__", str(_anz)))
print(f"Hintergrund-Auswahl mit {_anz} Bildern eingesetzt.")

# 38) Chat-Einstellungen: Technik ausblenden, sinnvolle feste Werte fuer alle
_c = "lib/pages/settings_chat/settings_chat_view.dart"
ersetze(_c,
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).formattedMessages,\n",
        "              if (WhatsUpAdmin.showOriginal)\n"
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).formattedMessages,\n")
ersetze(_c,
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).hideRoomsInSpaces,\n",
        "              if (WhatsUpAdmin.showOriginal)\n"
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).hideRoomsInSpaces,\n")
ersetze(_c,
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).hideInvalidOrUnknownMessageFormats,\n",
        "              if (WhatsUpAdmin.showOriginal)\n"
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).hideInvalidOrUnknownMessageFormats,\n")
ersetze(_c,
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).sendOnEnter,\n",
        "              if (WhatsUpAdmin.showOriginal)\n"
        "              SettingsSwitchListTile.adaptive(\n                title: L10n.of(context).sendOnEnter,\n")
_m = src / _c
_t = _m.read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    _m.write_text(_t)
ersetze("lib/config/setting_keys.dart",
        "    if (store.getBool(AppSettings.sendOnEnter.key) == null) {\n"
        "      await store.setBool(AppSettings.sendOnEnter.key, !PlatformInfos.isMobile);\n"
        "    }\n"
        "    if (store.getBool(AppSettings.doubleTapToReact.key) == null) {\n"
        "      await store.setBool(\n"
        "        AppSettings.doubleTapToReact.key,\n"
        "        PlatformInfos.isMobile,\n"
        "      );\n"
        "    }\n",
        "    if (kIsWeb) {\n"
        "      // WhatsUp: am Handy-Browser Enter = neue Zeile, Technik-Eintraege ausblenden\n"
        "      await store.setBool(AppSettings.sendOnEnter.key, false);\n"
        "      await store.setBool(AppSettings.hideUnknownEvents.key, true);\n"
        "      await store.setBool(AppSettings.renderHtml.key, true);\n"
        "      await store.setBool(AppSettings.hideRoomsInSpaces.key, false);\n"
        "    }\n"
        "    if (store.getBool(AppSettings.sendOnEnter.key) == null) {\n"
        "      await store.setBool(AppSettings.sendOnEnter.key, !PlatformInfos.isMobile);\n"
        "    }\n"
        "    if (store.getBool(AppSettings.doubleTapToReact.key) == null) {\n"
        "      await store.setBool(\n"
        "        AppSettings.doubleTapToReact.key,\n"
        "        PlatformInfos.isMobile || kIsWeb,\n"
        "      );\n"
        "    }\n")
print("Chat-Einstellungen vereinfacht.")

# 39) Eigene Namen fuer Kontakte (nur fuer mich sichtbar)
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_namen.dart",
            src / "lib" / "utils" / "whatsup_namen.dart")
import re as _re
_n = 0
for _p in (src / "lib").rglob("*.dart"):
    if _p.name == "whatsup_namen.dart":
        continue
    _t = _p.read_text(encoding="utf-8")
    _neu = _re.sub(r"\.getLocalizedDisplayname\(", ".whatsupName(", _t)
    _neu = _re.sub(r"\.calcDisplayname\(", ".whatsupCalcName(", _neu)
    if _neu != _t:
        _neu = _re.sub(r"^import ", "import 'package:fluffychat/utils/whatsup_namen.dart';\nimport ", _neu, count=1, flags=_re.M)
        _p.write_text(_neu, encoding="utf-8")
        _n += 1
ersetze("lib/pages/chat_details/chat_details_view.dart",
        "                        WhatsUpVerschwinden.tile(context, room),\n",
        "                        if (room.isDirectChat) WhatsUpNamen.tile(context, room),\n"
        "                        WhatsUpVerschwinden.tile(context, room),\n")
print(f"Eigene Kontaktnamen eingesetzt ({_n} Dateien).")

# 40) Stil-Seite: Platz unter dem letzten Regler (sonst greift die iPhone-Wischleiste)
ersetze("lib/pages/settings_style/settings_style_view.dart",
        "              onChanged: controller.changeFontSizeFactor,\n            ),\n          ],\n",
        "              onChanged: controller.changeFontSizeFactor,\n            ),\n"
        "            const SizedBox(height: 120),\n          ],\n")
print("Abstand unter Reglern eingesetzt.")

# 41) "Freunde einladen" ueberall gleich nennen (Profilbild-Menue, Neuer Chat)
ersetze("lib/l10n/intl_de.arb", '"inviteContact": "Kontakt einladen",', '"inviteContact": "Freunde einladen",')
ersetze("lib/l10n/intl_de.arb", '"shareInviteLink": "Einladungslink teilen",', '"shareInviteLink": "Freunde einladen",')
print("Menuepunkt Freunde einladen benannt.")

# 42) QR-Code fuehrt zum WhatsUp-Chat statt zu matrix.to
_q = src / "lib/widgets/qr_code_viewer.dart"
_t = _q.read_text()
_alt = "'https://matrix.to/#/$content'"
if _t.count(_alt) < 1:
    sys.exit("QR-Code-Stelle nicht gefunden")
_t = _t.replace(_alt, "(content.startsWith('@') ? WhatsUpAdmin.chatLink(content) : 'https://matrix.to/#/$content')")
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
_q.write_text(_t)
print("QR-Code auf WhatsUp-Link umgestellt.")
ersetze("lib/widgets/qr_code_viewer.dart",
        "                  const SizedBox(height: 8.0),\n                  SelectableText(\n                    content,\n",
        "                  const SizedBox(height: 12.0),\n"
        "                  Text(\n"
        "                    content.startsWith('@')\n"
        "                        ? 'Dein WhatsUp-Code. Wer ihn mit der Handy-Kamera scannt, '\n"
        "                            'kommt direkt in den Chat mit dir. Ist die Person noch nicht bei WhatsUp, '\n"
        "                            'schick ihr lieber eine Einladung (Profilbild › Freunde einladen).'\n"
        "                        : 'Mit der Handy-Kamera scannen, um diesen Chat zu öffnen.',\n"
        "                    textAlign: TextAlign.center,\n"
        "                    style: TextStyle(\n"
        "                      color: theme.colorScheme.onSurface,\n"
        "                      fontSize: 14,\n"
        "                    ),\n"
        "                  ),\n"
        "                  const SizedBox(height: 8.0),\n"
        "                  if (WhatsUpAdmin.showOriginal)\n"
        "                  SelectableText(\n                    content,\n")
print("QR-Beschreibung eingesetzt.")

# 43) Schwebende Leiste unten im Karbon-Look (wie sQueeze)
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_leiste.dart",
            src / "lib" / "utils" / "whatsup_leiste.dart")
_l = "lib/pages/chat_list/chat_list_view.dart"
ersetze(_l,
        "                floatingActionButton:\n                    !controller.isSearchMode &&\n",
        "                bottomNavigationBar:\n"
        "                    !controller.isSearchMode &&\n"
        "                        controller.activeSpaceId == null &&\n"
        "                        !FluffyThemes.isColumnMode(context)\n"
        "                    ? WhatsUpLeiste(controller)\n"
        "                    : null,\n"
        "                floatingActionButton:\n                    !controller.isSearchMode &&\n")
_m = src / _l
_t = _m.read_text()
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_leiste.dart';\nimport ", 1)
_m.write_text(_t)
print("Leiste unten eingesetzt.")

# 44) Neuer Chat: Liste aller WhatsUp-Leute zum Antippen, technische ID ausgeblendet
_np = "lib/pages/new_private_chat/new_private_chat_view.dart"
ersetze(_np,
        "                            title: Text(L10n.of(context).createGroup),\n"
        "                            onTap: () => context.go('/rooms/newgroup'),\n"
        "                          ),\n",
        "                            title: Text(L10n.of(context).createGroup),\n"
        "                            onTap: () => context.go('/rooms/newgroup'),\n"
        "                          ),\n"
        "                          WhatsUpAdmin.alleListe(context),\n")
ersetze(_np,
        "                          Padding(\n                            padding: const EdgeInsets.symmetric(\n                              horizontal: 18.0,\n                            ),\n                            child: SelectableText.rich(\n",
        "                          if (WhatsUpAdmin.showOriginal)\n"
        "                          Padding(\n                            padding: const EdgeInsets.symmetric(\n                              horizontal: 18.0,\n                            ),\n                            child: SelectableText.rich(\n")
_m = src / _np
_t = _m.read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    _m.write_text(_t)
print("Liste aller WhatsUp-Leute eingesetzt.")

# 45) Profilbild-Menue: "Hilfe & Erklärungen" statt rotem Herz
ersetze("lib/l10n/intl_de.arb", '"supportFluffyChat": "FluffyChat unterstützen",', '"supportFluffyChat": "Hilfe & Erklärungen",')
ersetze("lib/pages/chat_list/client_chooser_button.dart",
        "            Icon(Icons.favorite, color: Colors.red),\n",
        "            const Icon(Icons.help_outline),\n")
print("Hilfe im Profilbild-Menue.")

# 46: "Tag" heisst jetzt "Ordner" (verstaendlicher), Hilfe erklaert es.
for alt, neu in [
    ('"tagName": "Tag-Name"', '"tagName": "Name des Ordners, z. B. Familie"'),
    ('"addTag": "Tag hinzufügen"', '"addTag": "In Ordner legen"'),
    ('"removeTag": "Tag entfernen"', '"removeTag": "Aus Ordner nehmen"'),
    ('"createNewTag": "Neuen tag erstellen"', '"createNewTag": "Neuer Ordner"'),
    ('"setLowPriority": "Niedrige Priorität festlegen"', '"setLowPriority": "Nach unten schieben"'),
    ('"unsetLowPriority": "Niedrige Priorität aufheben"', '"unsetLowPriority": "Nicht mehr unten"'),
]:
    ersetze("lib/l10n/intl_de.arb", alt, neu)
print("Ordner statt Tag.")

# 47: Filterknoepfe oben weg (Leiste unten macht das). Nur eigene Ordner bleiben oben, falls vorhanden.
ersetze(
    "lib/pages/chat_list/chat_list_body.dart",
    "if (client.rooms.isNotEmpty && !controller.isSearchMode)\n                  Container(",
    "if (client.rooms.isNotEmpty && !controller.isSearchMode && controller.roomTags.isNotEmpty)\n                  Container(",
)
ersetze(
    "lib/pages/chat_list/chat_list_body.dart",
    "...ActiveFilter.values\n                            .where((filter) => filter != ActiveFilter.tag)",
    "...ActiveFilter.values\n                            .where((filter) => filter == ActiveFilter.allChats)",
)
print("Filterknoepfe oben nur noch fuer Ordner.")

# 48: Profilbild oben weg, stattdessen bei "Du" in der Leiste (oeffnet dasselbe Menue)
ersetze(
    "lib/pages/chat_list/client_chooser_button.dart",
    "  const ClientChooserButton(this.controller, {super.key});",
    "  final bool inLeiste;\n  const ClientChooserButton(this.controller, {super.key, this.inLeiste = false});",
)
ersetze(
    "lib/pages/chat_list/client_chooser_button.dart",
    """          icon: Avatar(
            mxContent: snapshot.data?.avatarUrl,
            name: snapshot.data?.displayName ?? client?.userID?.localpart,
            size: 32,
          ),""",
    """          position: inLeiste ? PopupMenuPosition.over : null,
          padding: inLeiste ? EdgeInsets.zero : const EdgeInsets.all(8),
          icon: inLeiste ? null : Avatar(
            mxContent: snapshot.data?.avatarUrl,
            name: snapshot.data?.displayName ?? client?.userID?.localpart,
            size: 32,
          ),
          child: !inLeiste ? null : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Avatar(
                mxContent: snapshot.data?.avatarUrl,
                name: snapshot.data?.displayName ?? client?.userID?.localpart,
                size: 26,
              ),
              const SizedBox(height: 2),
              Text(
                'Du',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 7),
            ],
          ),""",
)
ersetze(
    "lib/pages/chat_list/client_chooser_button.dart",
    "        borderRadius: BorderRadius.circular(99),",
    "        borderRadius: BorderRadius.circular(inLeiste ? 16 : 99),",
)
ersetze(
    "lib/pages/chat_list/chat_list_header.dart",
    ": SizedBox(width: 0, child: ClientChooserButton(controller)),",
    ": isColumnMode ? SizedBox(width: 0, child: ClientChooserButton(controller)) : const SizedBox.shrink(),",
)
print("Profilbild jetzt bei Du unten.")

# 49: Hinweis "Ende-zu-Ende-verschluesselt" unter der Chatliste und im Eingabefeld
ersetze(
    "lib/pages/chat_list/chat_list_body.dart",
    """                      activeChat: controller.activeChat == room.id,
                    );
                  },
                ),
              ),
          ],""",
    """                      activeChat: controller.activeChat == room.id,
                    );
                  },
                ),
              ),
            if (client.prevBatch != null && !controller.isSearchMode)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 120),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Alle Chats und Anrufe sind Ende-zu-Ende-verschlüsselt.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],""",
)
ersetze("lib/l10n/intl_de.arb", '"writeAMessage": "Schreibe eine Nachricht …"',
        '"writeAMessage": "Verschlüsselte Nachricht …"')
print("Verschluesselungs-Hinweis eingesetzt.")

# 50: Chat-Backup mit eigenem Passwort in den Einstellungen
ersetze("lib/pages/settings/settings_view.dart", "            if (WhatsUpAdmin.isAdminMode(context))\n            SwitchListTile.adaptive(",
        "            const WhatsUpBackupTile(),\n            if (WhatsUpAdmin.isAdminMode(context))\n            SwitchListTile.adaptive(")
ersetze("lib/pages/settings/settings_view.dart", "import 'package:fluffychat/utils/whatsup_admin.dart';\n",
        "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport 'package:fluffychat/utils/whatsup_backup.dart';\n")
print("Chat-Backup eingesetzt.")

# 51: Schriftart waehlbar (Einstellungen > Aussehen)
for f in (fonts / "extra").glob("*.ttf"):
    shutil.copy(f, ziel / f.name)
_fam = ""
for n in ("Roboto", "Atkinson", "Lora", "ComicNeue", "Caveat"):
    _fam += (f"    - family: {n}\n      fonts:\n"
             f"        - asset: assets/fonts/{n}-Regular.ttf\n"
             f"        - asset: assets/fonts/{n}-Bold.ttf\n          weight: 700\n")
ersetze("pubspec.yaml", "  fonts:\n    - family: Nunito\n", "  fonts:\n" + _fam + "    - family: Nunito\n")
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_schrift.dart",
            src / "lib" / "utils" / "whatsup_schrift.dart")
ersetze("lib/config/themes.dart", "      fontFamily: 'Nunito',\n      scaffoldBackgroundColor",
        "      fontFamily: WhatsUpSchrift.aktuell,\n      scaffoldBackgroundColor")
ersetze("lib/config/themes.dart", "import 'package:fluffychat/config/app_config.dart';\n",
        "import 'package:fluffychat/config/app_config.dart';\nimport 'package:fluffychat/utils/whatsup_schrift.dart';\n")
ersetze("lib/pages/settings_style/settings_style_view.dart",
        "            ListTile(\n              title: Text(L10n.of(context).fontSize),",
        "            WhatsUpSchrift.tile(context),\n            ListTile(\n              title: Text(L10n.of(context).fontSize),")
ersetze("lib/pages/settings_style/settings_style_view.dart",
        "import 'package:fluffychat/utils/whatsup_admin.dart';\n",
        "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport 'package:fluffychat/utils/whatsup_schrift.dart';\n")
print("Schriftart waehlbar.")

# 52: Absturzbericht nicht oeffentlich auf GitHub, sondern verschluesselt an Pat
_t = (src / "lib/utils/error_reporter.dart").read_text()
_neu = '''          AdaptiveDialogAction(
            onPressed: () async {
              Clipboard.setData(ClipboardData(text: text));
              final client = Matrix.of(context).client;
              final ok = await WhatsUpProblem.senden(client, '⚠️ WhatsUp-Fehlerbericht:\\n\\n$text');
              if (!context.mounted) return;
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(ok ? 'Danke! Der Bericht ging verschlüsselt an Pat.' : 'Senden hat nicht geklappt.')),
              );
            },
            child: const Text('An Pat senden'),
          ),'''
_t, _n = re.subn(r"          AdaptiveDialogAction\(\n            onPressed: \(\) async \{\n              final existingIssueUrl.*?child: Text\(L10n\.of\(context\)\.report\),\n          \),",
                 lambda m: _neu, _t, flags=re.S)
if _n != 1:
    sys.exit("Fehlerbericht-Knopf nicht gefunden")
_t = _t.replace("import 'package:fluffychat/widgets/fluffy_chat_app.dart';\n",
                "import 'package:fluffychat/widgets/fluffy_chat_app.dart';\nimport 'package:fluffychat/widgets/matrix.dart';\nimport 'package:fluffychat/utils/whatsup_problem.dart';\n", 1)
(src / "lib/utils/error_reporter.dart").write_text(_t)
print("Fehlerbericht geht an Pat.")

# 53: "Problem melden" in den Einstellungen
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_problem.dart",
            src / "lib" / "utils" / "whatsup_problem.dart")
ersetze("lib/pages/settings/settings_view.dart", "            const WhatsUpBackupTile(),\n",
        "            const WhatsUpBackupTile(),\n            WhatsUpProblem.tile(context),\n")
ersetze("lib/pages/settings/settings_view.dart", "import 'package:fluffychat/utils/whatsup_backup.dart';\n",
        "import 'package:fluffychat/utils/whatsup_backup.dart';\nimport 'package:fluffychat/utils/whatsup_problem.dart';\n")
print("Problem melden eingesetzt.")

# 54: Ueber-Fenster: Quellcode, Protokolle, Erweiterte Konfiguration nur im Admin-Modus
ersetze("lib/utils/platform_infos.dart",
        "        Text(l10n.versionWithNumber(version)),\n        TextButton.icon(",
        "        Text(l10n.versionWithNumber(version)),\n        if (WhatsUpAdmin.isAdminMode(context)) ...[\n        TextButton.icon(")
ersetze("lib/utils/platform_infos.dart",
        "              label: Text(l10n.advancedConfigs),\n            );\n          },\n        ),\n      ],",
        "              label: Text(l10n.advancedConfigs),\n            );\n          },\n        ),\n        ],\n      ],")
ersetze("lib/utils/platform_infos.dart", "import 'package:fluffychat/l10n/l10n.dart';\n",
        "import 'package:fluffychat/l10n/l10n.dart';\nimport 'package:fluffychat/utils/whatsup_admin.dart';\n")
print("Ueber-Fenster entschaerft.")

# 55: Problem-Chats nur im eigenen Reiter "🛠️ Probleme", nicht bei den normalen Chats
ersetze("lib/pages/chat_list/chat_list.dart",
        "      .where((r) => !WhatsUpAdmin.hideInList(context, r))\n",
        "      .where((r) => !WhatsUpAdmin.hideInList(context, r))\n"
        "      .where((r) => activeFilter == ActiveFilter.tag || !r.name.startsWith('🛠️ Problem'))\n")
print("Problem-Chats im eigenen Reiter.")

# 56: Tastatur bleibt nach dem Senden offen (Senden-Knopf nimmt dem Textfeld den Fokus nicht weg)
ersetze("lib/pages/chat/chat_input_row.dart",
        "                        : IconButton(\n                            key: Key('send_button'),",
        "                        : TextFieldTapRegion(child: ExcludeFocus(child: IconButton(\n                            key: Key('send_button'),")
ersetze("lib/pages/chat/chat_input_row.dart",
        "                            icon: const Icon(Icons.send_outlined),\n                          ),\n",
        "                            icon: const Icon(Icons.send_outlined),\n                          ))),\n")
print("Tastatur bleibt offen.")

# 57: Konto-Bereich im Du-Menue (Konten, "Konto hinzufuegen") nur im Admin-Modus
_f = "lib/pages/chat_list/client_chooser_button.dart"
ersetze(_f, "      const PopupMenuDivider(),\n      for (final bundle in bundles) ...[",
        "      if (WhatsUpAdmin.isAdminMode(context)) ...[\n      const PopupMenuDivider(),\n      for (final bundle in bundles) ...[")
ersetze(_f, "            Text(L10n.of(context).addAccount),\n          ],\n        ),\n      ),\n    ];",
        "            Text(L10n.of(context).addAccount),\n          ],\n        ),\n      ),\n      ],\n    ];")
_t = (src / _f).read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    (src / _f).write_text(_t)
print("Konto hinzufuegen nur Admin.")

# 58: Bearbeiten im Web mit echtem Textfeld (Cursor laesst sich normal setzen)
shutil.copy(pathlib.Path(__file__).resolve().parent.parent / "dart" / "whatsup_editor.dart",
            src / "lib" / "utils" / "whatsup_editor.dart")
ersetze("lib/pages/chat/chat.dart",
        "  void editSelectedEventAction() {\n    _startEditingEvent(selectedEvents.first, clearSelection: true);\n  }\n",
        "  void editSelectedEventAction() {\n    _startEditingEvent(selectedEvents.first, clearSelection: true);\n"
        "    if (kIsWeb) {\n"
        "      inputFocus.unfocus();\n"
        "      WhatsUpEditor.oeffnen(\n"
        "        sendController.text,\n"
        "        speichern: (t) {\n"
        "          sendController.text = t;\n"
        "          send();\n"
        "        },\n"
        "        abbrechen: cancelReplyEventAction,\n"
        "      );\n"
        "    }\n"
        "  }\n")
_t = (src / "lib/pages/chat/chat.dart").read_text()
_t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_editor.dart';\nimport ", 1)
(src / "lib/pages/chat/chat.dart").write_text(_t)
print("Bearbeiten mit echtem Textfeld.")

# 59: Import fuer Kontakt-Filter in der Personensuche
_f = src / "lib/pages/new_private_chat/new_private_chat.dart"
_t = _f.read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    _f.write_text(_t)
print("Keine Fremden in der Suche.")

# 60: "Freunde einladen" im Du-Menue nur fuer Pat; andere teilen nur ihren Kontakt-Link (Leiste)
ersetze("lib/pages/chat_list/client_chooser_button.dart",
        "      PopupMenuItem(\n        value: SettingsAction.invite,",
        "      if (WhatsUpAdmin.isAdmin(context))\n      PopupMenuItem(\n        value: SettingsAction.invite,")
print("Einladen nur Pat.")

# 61: Haken (gesendet/gelesen) auch in der Chatliste bei der letzten eigenen Nachricht (wie WhatsApp)
ersetze("lib/pages/chat_list/chat_list_item.dart",
        "                    const SizedBox(width: 4),\n                  ],\n                  AnimatedSize(\n",
        "                    const SizedBox(width: 4),\n                  ],\n"
        "                  if (typingText.isEmpty &&\n"
        "                      ownMessage &&\n"
        "                      lastEvent != null &&\n"
        "                      lastEvent.status.isSent)\n"
        "                    Padding(\n"
        "                      padding: const EdgeInsets.only(right: 4.0),\n"
        "                      child: WhatsUpAdmin.ticks(context, lastEvent),\n"
        "                    ),\n"
        "                  AnimatedSize(\n")
_m = src / "lib/pages/chat_list/chat_list_item.dart"
_t = _m.read_text()
if "whatsup_admin.dart" not in _t:
    _t = _t.replace("import ", "import 'package:fluffychat/utils/whatsup_admin.dart';\nimport ", 1)
    _m.write_text(_t)
print("Haken in der Chatliste.")

# 62: Ungelesen-Zahl immer als blaue Blase mit Zahl, Uhrzeit blau bei neuen Nachrichten (Pat-Wunsch)
_u = "lib/pages/chat_list/unread_bubble.dart"
ersetze(_u,
        "        color: room.highlightCount > 0\n            ? theme.colorScheme.error\n            : hasNotifications ||",
        "        color: true\n            ? const Color(0xFF6D8BFF)\n            : hasNotifications ||")
ersetze(_u,
        "                color: room.highlightCount > 0\n                    ? theme.colorScheme.onError\n                    : hasNotifications",
        "                color: true\n                    ? const Color(0xFFFFFFFF)\n                    : hasNotifications")
ersetze(_u,
        "      child: hasNotifications || room.markedUnread\n",
        "      child: hasNotifications\n")
ersetze("lib/pages/chat_list/chat_list_item.dart",
        "                          color: room.highlightCount >= 1\n                              ? theme.colorScheme.error\n                              : room.hasNewMessages\n                              ? theme.colorScheme.primary\n                              : null,",
        "                          color: room.hasNewMessages || hasNotifications\n                              ? const Color(0xFF6D8BFF)\n                              : null,")
print("Blaue Ungelesen-Blase und Uhrzeit.")

# 63: Chat-Karten etwas flacher (Pat-Wunsch)
ersetze("lib/pages/chat_list/chat_list_item.dart",
        "              minVerticalPadding: 16,\n",
        "              minVerticalPadding: 6,\n              minTileHeight: 58,\n              visualDensity: const VisualDensity(vertical: -2),\n")
print("Chat-Karten flacher.")
