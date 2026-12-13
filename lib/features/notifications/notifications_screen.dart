import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../providers.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentProfileProvider).valueOrNull;
    final list = ref.watch(notificationsProvider).valueOrNull ?? const <AppNotification>[];
    final title = ref.tr('notifications');
    return SingleChildScrollView(
      child: PageWidth(
        max: 760,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: sectionTitle('LOCAL · SANS SERVEUR', title)),
              if (me != null) TextButton(onPressed: () => ref.read(notifRepoProvider).markAllRead(me.id), child: const Text('Tout marquer lu', style: TextStyle(color: C.ink))),
            ]),
            const SizedBox(height: 20),
            if (list.isEmpty) Card2(child: Text('Aucune notification.', style: T.small)),
            for (final n in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card2(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(margin: const EdgeInsets.only(top: 6, right: 12), width: 8, height: 8, decoration: BoxDecoration(color: n.isRead ? C.line : C.accent, shape: BoxShape.circle)),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(n.title, style: T.title.copyWith(fontSize: 15)),
                        const SizedBox(height: 2),
                        Text(n.body, style: T.small),
                      ]),
                    ),
                    Text(fmtDate(n.createdAt), style: T.small.copyWith(fontSize: 11)),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
