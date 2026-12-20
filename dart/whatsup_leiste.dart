// WhatsUp: schwebende Leiste unten (Karbon, Goldkante, aktiver Punkt blau mit Strich)
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_list/client_chooser_button.dart';
import 'package:fluffychat/utils/fluffy_share.dart';
import 'package:fluffychat/utils/whatsup_admin.dart';
import 'package:fluffychat/utils/whatsup_namen.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class WhatsUpLeiste extends StatelessWidget {
  final ChatListController controller;
  const WhatsUpLeiste(this.controller, {super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dunkel = theme.brightness == Brightness.dark;
    final f = controller.activeFilter;
    const radius = BorderRadius.all(Radius.circular(26));
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Container(
          padding: const EdgeInsets.only(top: 1.2),
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.3],
              colors: [
                const Color(0x99D9A650),
                dunkel ? const Color(0xFF2A2D35) : const Color(0xFFDDE0E7),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: dunkel ? const Color(0x80000000) : const Color(0x22000000),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: dunkel ? const Color(0xFF15171C) : Colors.white,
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
              child: SizedBox(
                height: 66,
                child: Row(
                  children: [
                    _Punkt(
                      icon: Icons.chat_bubble_outline,
                      label: 'Chats',
                      zahl: true,
                      aktiv: f == ActiveFilter.allChats || f == ActiveFilter.messages,
                      onTap: () => controller.setActiveFilter(ActiveFilter.allChats, null),
                    ),
                    _Punkt(
                      icon: Icons.mark_chat_unread_outlined,
                      label: 'Ungelesen',
                      aktiv: f == ActiveFilter.unread,
                      onTap: () => controller.setActiveFilter(ActiveFilter.unread, null),
                    ),
                    _Punkt(
                      icon: Icons.groups_outlined,
                      label: 'Gruppen',
                      aktiv: f == ActiveFilter.groups,
                      onTap: () => controller.setActiveFilter(ActiveFilter.groups, null),
                    ),
                    _Punkt(
                      icon: Icons.call_outlined,
                      label: 'Anrufe',
                      aktiv: false,
                      onTap: () => _anrufe(context),
                    ),
                    _Punkt(
                      icon: WhatsUpAdmin.isAdmin(context)
                          ? Icons.person_add_alt_outlined
                          : Icons.qr_code_2,
                      label: WhatsUpAdmin.isAdmin(context) ? 'Einladen' : 'Mein Link',
                      aktiv: false,
                      onTap: () => FluffyShare.shareInviteLink(context),
                    ),
                    Expanded(
                      child: ClientChooserButton(controller, inLeiste: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void _anrufe(BuildContext context) {
  final client = Matrix.of(context).client;
  final kontakte = client.rooms
      .where((r) => r.isDirectChat && r.membership.name == 'join')
      .toList()
    ..sort((a, b) => b.latestEventReceivedTime.compareTo(a.latestEventReceivedTime));
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (c) => SafeArea(
      child: SizedBox(
        height: MediaQuery.of(c).size.height * 0.7,
        child: Column(
          children: [
            const ListTile(
              title: Text('Anrufen', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              subtitle: Text('Tippe auf das Telefon. Anrufe sind Ende-zu-Ende verschlüsselt.'),
            ),
            Expanded(
              child: kontakte.isEmpty
                  ? const Center(child: Text('Noch keine Kontakte. Lade Freunde ein!'))
                  : ListView.builder(
                      itemCount: kontakte.length,
                      itemBuilder: (c2, i) {
                        final r = kontakte[i];
                        return ListTile(
                          leading: Avatar(mxContent: r.avatar, name: r.whatsupName()),
                          title: Text(r.whatsupName()),
                          trailing: IconButton(
                            icon: Icon(Icons.call, color: Theme.of(c2).colorScheme.primary),
                            onPressed: () {
                              Navigator.of(c).pop();
                              context.go('/rooms/${r.id}?action=call');
                            },
                          ),
                          onTap: () {
                            Navigator.of(c).pop();
                            context.go('/rooms/${r.id}?action=call');
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Punkt extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool aktiv;
  final VoidCallback onTap;
  final bool zahl;
  const _Punkt({
    this.zahl = false,
    required this.icon,
    required this.label,
    required this.aktiv,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grau = theme.colorScheme.onSurfaceVariant;
    final farbe = aktiv ? theme.colorScheme.primary : grau;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            zahl
                ? Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(icon, color: farbe, size: 24),
                      Positioned(
                        right: -14,
                        top: -7,
                        child: _GesamtZahl(),
                      ),
                    ],
                  )
                : Icon(icon, color: farbe, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 11,
                color: aktiv ? theme.colorScheme.onSurface : grau,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 3,
              width: aktiv ? 26 : 0,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


// Gesamtzahl ungelesener Nachrichten als blaue Blase (wie WhatsApp)
class _GesamtZahl extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final client = Matrix.of(context).client;
    return StreamBuilder(
      stream: client.onSync.stream,
      builder: (context, _) {
        var n = 0;
        for (final r in client.rooms) {
          if (r.membership.name != 'join' || r.isSpace) continue;
          if (WhatsUpAdmin.hideInList(context, r)) continue;
          n += r.notificationCount;
        }
        if (n == 0) return const SizedBox.shrink();
        final text = n > 99 ? '99+' : '$n';
        return Container(
          constraints: const BoxConstraints(minWidth: 20),
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF6D8BFF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w800,
              fontSize: 11,
              color: Color(0xFFFFFFFF),
            ),
          ),
        );
      },
    );
  }
}
