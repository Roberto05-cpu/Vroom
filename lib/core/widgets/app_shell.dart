import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/db/app_database.dart';
import '../../providers.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

class _NavItem {
  final String label;
  final String path;
  const _NavItem(this.label, this.path);
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});
  final Widget child;

  List<_NavItem> _items(WidgetRef ref, Profile? p) {
    final items = <_NavItem>[
      _NavItem(ref.tr('nav.vehicles'), '/catalog'),
      _NavItem(ref.tr('nav.rain'), '/rain'),
      _NavItem(ref.tr('nav.drivers'), '/drivers'),
      _NavItem(ref.tr('nav.checkpoints'), '/checkpoints'),
    ];
    if (p?.role == 'client') items.add(_NavItem(ref.tr('nav.bookings'), '/bookings'));
    if (p?.role == 'owner') items.add(_NavItem(ref.tr('nav.owner'), '/owner'));
    if (p?.role == 'admin') items.add(_NavItem(ref.tr('nav.admin'), '/admin'));
    return items;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = isWide(context);
    final p = ref.watch(currentProfileProvider).valueOrNull;
    final unread = ref.watch(unreadCountProvider);
    final lang = ref.watch(localeProvider);
    final items = _items(ref, p);
    final loc = GoRouterState.of(context).uri.path;
    final scoreLabel = ref.tr('score');
    final kycLabel = ref.tr('kyc');
    final logoutLabel = ref.tr('logout');

    Widget logo = GestureDetector(
      onTap: () => context.go('/'),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('Vroom', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -1, color: C.ink)),
          Container(margin: const EdgeInsets.only(left: 2, top: 10), width: 6, height: 6, decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle)),
        ]),
      ),
    );

    final actions = <Widget>[
      TextButton(
        onPressed: () => ref.read(localeProvider.notifier).toggle(),
        child: Text(lang == 'fr' ? 'EN' : 'FR', style: const TextStyle(color: C.ink, fontWeight: FontWeight.w600, fontSize: 12)),
      ),
      Stack(clipBehavior: Clip.none, children: [
        IconButton(onPressed: () => context.go('/notifications'), icon: const Icon(Icons.notifications_none_rounded, color: C.ink)),
        if (unread > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(color: C.accent, borderRadius: BorderRadius.circular(10)),
              child: Text('$unread', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
            ),
          ),
      ]),
      PopupMenuButton<String>(
        tooltip: 'Profil',
        offset: const Offset(0, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (v) {
          if (v == 'logout') {
            ref.read(sessionProvider.notifier).logout();
          } else {
            context.go(v);
          }
        },
        itemBuilder: (_) => [
          PopupMenuItem(enabled: false, child: Text(p?.fullName ?? '', style: const TextStyle(fontWeight: FontWeight.w600, color: C.ink))),
          if (p?.role == 'client') ...[
            PopupMenuItem(value: '/score', child: Text('$scoreLabel · ${p?.score ?? 0}/100')),
            PopupMenuItem(value: '/kyc', child: Text(kycLabel)),
          ],
          PopupMenuItem(value: 'logout', child: Text(logoutLabel)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: CircleAvatar(
            radius: 16,
            backgroundColor: C.ink,
            child: Text(
              (p?.fullName.isNotEmpty ?? false) ? p!.fullName[0].toUpperCase() : '?',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
    ];

    return Scaffold(
      backgroundColor: C.bg,
      drawer: wide
          ? null
          : Drawer(
              backgroundColor: C.bg,
              child: SafeArea(
                child: ListView(padding: const EdgeInsets.all(24), children: [
                  logo,
                  const SizedBox(height: 28),
                  for (final it in items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(it.label,
                          style: TextStyle(fontSize: 20, fontWeight: loc == it.path ? FontWeight.w700 : FontWeight.w500)),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(it.path);
                      },
                    ),
                ]),
              ),
            ),
      appBar: AppBar(
        backgroundColor: C.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        titleSpacing: wide ? 40 : 0,
        automaticallyImplyLeading: false,
        leading: wide
            ? null
            : Builder(
                builder: (ctx) => IconButton(
                  icon: const Icon(Icons.menu_rounded, color: C.ink),
                  onPressed: () => Scaffold.of(ctx).openDrawer(),
                ),
              ),
        title: Row(children: [
          if (!wide) const SizedBox(width: 0),
          logo,
          if (wide) ...[
            const Spacer(),
            for (final it in items)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: () => context.go(it.path),
                    child: Text(it.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: loc == it.path ? FontWeight.w700 : FontWeight.w500,
                          color: loc == it.path ? C.ink : C.muted,
                        )),
                  ),
                ),
              ),
            const Spacer(),
          ],
        ]),
        actions: actions,
        shape: const Border(bottom: BorderSide(color: C.line, width: 0.8)),
      ),
      body: child,
    );
  }
}
