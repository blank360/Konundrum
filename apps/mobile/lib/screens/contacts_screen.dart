import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../controllers/mode_controller.dart';
import '../controllers/snapshot_controller.dart';
import '../core/theme.dart';

class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isNight = ref.watch(modeControllerProvider).isNightMode;
    final snapshot = ref.watch(snapshotProvider).snapshot;
    final contacts = snapshot.itemsByModule['important_contacts'] ?? const [];
    final accent = isNight ? AppTheme.neonPink : const Color(0xFF0D9488);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: isNight ? AppTheme.obsidianCard : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isNight ? accent.withValues(alpha: 0.35) : AppTheme.dayBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(LucideIcons.shieldCheck, color: accent, size: 22),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Verified Campus Helplines',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Offline-cached from R2 snapshot so SOS numbers work with zero signal.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...contacts.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(LucideIcons.phoneCall, size: 19, color: accent),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            c.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted,
                            ),
                          ),
                          if (c.contactInfo != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              c.contactInfo!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (c.contactInfo != null)
                      IconButton(
                        icon: const Icon(LucideIcons.copy, size: 18),
                        tooltip: 'Copy number',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: c.contactInfo!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Copied ${c.contactInfo}')),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
