// WhatsUp: schwebende Leiste unten (Karbon, Goldkante, aktiver Punkt blau mit Strich)
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/utils/fluffy_share.dart';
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
                      icon: Icons.person_add_alt_outlined,
                      label: 'Einladen',
                      aktiv: false,
                      onTap: () => FluffyShare.shareInviteLink(context),
                    ),
                    _Punkt(
                      icon: Icons.person_outline,
                      label: 'Du',
                      aktiv: false,
                      onTap: () => context.go('/rooms/settings'),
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

class _Punkt extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool aktiv;
  final VoidCallback onTap;
  const _Punkt({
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
            Icon(icon, color: farbe, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w800,
                fontSize: 12,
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
