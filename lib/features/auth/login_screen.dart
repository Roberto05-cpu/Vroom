import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/floating_vehicle.dart';
import '../../core/widgets/ui.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/repositories.dart';
import '../../providers.dart';

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  static const _roleLabel = {'client': 'Client', 'owner': 'Loueur', 'admin': 'Administrateur'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider).valueOrNull ?? const <Profile>[];
    final title = ref.tr('login.title');
    final sub = ref.tr('login.sub');
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          child: PageWidth(
            max: 820,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 36),
              Row(children: [
                const Text('Vroom', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -1)),
                Container(margin: const EdgeInsets.only(left: 2, top: 12), width: 7, height: 7, decoration: const BoxDecoration(color: C.accent, shape: BoxShape.circle)),
                const Spacer(),
                TextButton(onPressed: () => ref.read(localeProvider.notifier).toggle(), child: Text(ref.watch(localeProvider) == 'fr' ? 'EN' : 'FR', style: const TextStyle(color: C.ink))),
              ]),
              const SizedBox(height: 24),
              const Center(child: FloatingVehicle(category: 'suv', color: Color(0xFF3F6B4E), width: 300)),
              const SizedBox(height: 16),
              Text(title, style: T.display.copyWith(fontSize: isPhoneW(context) ? 40 : 56)),
              const SizedBox(height: 12),
              Text(sub, style: T.small.copyWith(fontSize: 15)),
              const SizedBox(height: 28),
              for (final p in profiles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card2(
                    onTap: () => ref.read(sessionProvider.notifier).login(p.id),
                    child: Row(children: [
                      CircleAvatar(backgroundColor: C.ink, child: Text(p.fullName[0], style: const TextStyle(color: Colors.white))),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.fullName, style: T.title),
                          const SizedBox(height: 3),
                          Text('${_roleLabel[p.role] ?? p.role} · ${p.phone}', style: T.small),
                        ]),
                      ),
                      if (p.role == 'client') Tag('Score ${p.score}', color: C.ink),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ]),
                  ),
                ),
              const SizedBox(height: 8),
              PillButton(label: 'Créer un profil', outlined: true, icon: Icons.add_rounded, onPressed: () => _create(context, ref)),
              const SizedBox(height: 40),
            ]),
          ),
        ),
      ),
    );
  }

  bool isPhoneW(BuildContext c) => MediaQuery.sizeOf(c).width < 600;

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String role = 'client';
    var isCreating = false;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: C.bg,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setS) => SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Form(
                key: formKey,
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Nouveau profil', style: T.h2),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: name,
                    textCapitalization: TextCapitalization.words,
                    decoration: dec('Nom complet'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Indiquez votre nom complet.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: dec('Téléphone', hint: '6XXXXXXXX ou +237 6XXXXXXXX'),
                    validator: (value) => normalizeCameroonPhone(value ?? '') == null
                        ? 'Entrez un numéro camerounais valide (9 chiffres, commençant par 6).'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, children: [
                    for (final r in const ['client', 'owner'])
                      ChoiceChip(
                        label: Text(_roleLabel[r]!),
                        selected: role == r,
                        onSelected: isCreating ? null : (_) => setS(() => role = r),
                      ),
                  ]),
                  const SizedBox(height: 20),
                  PillButton(
                    label: 'Créer et continuer',
                    loading: isCreating,
                    onPressed: isCreating
                        ? null
                        : () async {
                            if (!(formKey.currentState?.validate() ?? false)) return;
                            setS(() => isCreating = true);
                            try {
                              final id = await ref.read(profileRepoProvider).create(
                                    name: name.text.trim(),
                                    phone: phone.text.trim(),
                                    role: role,
                                  );
                              if (!ctx.mounted || !context.mounted) return;
                              ref.read(sessionProvider.notifier).login(id);
                              Navigator.pop(ctx);
                            } catch (error, stackTrace) {
                              debugPrint('Profile creation failed: $error\n$stackTrace');
                              if (!ctx.mounted || !context.mounted) return;
                              setS(() => isCreating = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('La création du profil a échoué. Réessayez.')),
                              );
                            }
                          },
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    } finally {
      name.dispose();
      phone.dispose();
    }
  }
}
