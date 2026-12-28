import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../controllers/mode_controller.dart';
import '../controllers/snapshot_controller.dart';
import '../core/env.dart';
import '../core/theme.dart';
import '../models/snapshot.dart';
import '../widgets/icon_mapper.dart';
import '../widgets/waiver_modal.dart';

class ModuleDetailScreen extends ConsumerStatefulWidget {
  const ModuleDetailScreen({super.key, required this.moduleId});

  final String moduleId;

  @override
  ConsumerState<ModuleDetailScreen> createState() => _ModuleDetailScreenState();
}

class _ModuleDetailScreenState extends ConsumerState<ModuleDetailScreen> {
  Future<void> _openCreateItemSheet(CampusModule mod, bool isNight) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final locCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    File? pickedImage;
    bool submitting = false;

    final isCab = mod.id == 'cab_share';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isNight ? AppTheme.obsidianCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCab ? 'Post a Cab Share Ride' : 'Sell Old Stuff & Books',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: isCab
                            ? 'Route & Time (e.g. Gate 1 → Airport 6 AM)'
                            : 'Item Name',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: isCab
                            ? 'Seats left, cab type & split info'
                            : 'Condition, edition & pickup notes',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: priceCtrl,
                            decoration: InputDecoration(
                              labelText: isCab ? 'Per Seat (e.g. ₹250)' : 'Price (e.g. ₹650)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: locCtrl,
                            decoration: InputDecoration(
                              labelText: 'Pickup / Hostel',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: contactCtrl,
                      decoration: InputDecoration(
                        labelText: 'Contact (TG handle / Phone)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    if (!isCab) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picker = ImagePicker();
                          final xfile = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1200,
                            imageQuality: 80,
                          );
                          if (xfile != null) {
                            setModalState(() => pickedImage = File(xfile.path));
                          }
                        },
                        icon: const Icon(LucideIcons.imagePlus, size: 16),
                        label: Text(
                          pickedImage == null
                              ? 'Attach Optional Photo (Uploaded to R2)'
                              : 'Photo attached ✓',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                setModalState(() => submitting = true);
                                try {
                                  final repo = ref.read(swrRepositoryProvider);
                                  String? imageUrl;
                                  if (pickedImage != null) {
                                    imageUrl = await repo.uploadSellImage(pickedImage!);
                                  }
                                  await repo.postStudentItem(
                                    moduleId: mod.id,
                                    title: titleCtrl.text.trim(),
                                    description: descCtrl.text.trim(),
                                    location: locCtrl.text.trim(),
                                    priceLabel: priceCtrl.text.trim(),
                                    contactInfo: contactCtrl.text.trim(),
                                    imageUrl: imageUrl,
                                  );
                                  await ref.read(snapshotProvider.notifier).syncSilently();
                                  if (ctx.mounted) Navigator.of(ctx).pop();
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          e.toString().replaceFirst('Exception: ', ''),
                                        ),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) setModalState(() => submitting = false);
                                }
                              },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(submitting ? 'Publishing...' : 'Publish to Campus'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNight = ref.watch(modeControllerProvider).isNightMode;
    final snapshotState = ref.watch(snapshotProvider);
    final snapshot = snapshotState.snapshot;

    final mod = snapshot.modules.firstWhere(
      (m) => m.id == widget.moduleId,
      orElse: () => CampusModule(
        id: widget.moduleId,
        title: widget.moduleId,
        subtitle: '',
        mode: 'day',
        iconKey: 'sparkles',
        accentColor: '#2563EB',
        allowUserPosts: false,
        isHidden: false,
        order: 99,
      ),
    );

    final items = snapshot.itemsByModule[mod.id] ?? const <ModuleItem>[];
    final accent = parseHexColor(mod.accentColor);
    final canPostHere = mod.id == 'cab_share' || mod.id == 'sell_stuff';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          mod.title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: isNight
                ? FilledButton.icon(
                    onPressed: () => ref.read(modeControllerProvider.notifier).exitNightMode(),
                    icon: const Icon(LucideIcons.sun, size: 14),
                    label: const Text('Exit Night'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.neonPink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  )
                : InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () async {
                      final accepted = await WaiverModal.show(context, snapshot.waiver);
                      if (accepted) {
                        ref
                            .read(modeControllerProvider.notifier)
                            .unlockNightMode(waiverVersion: snapshot.waiver.version);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.moon, size: 13, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            'Night',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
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
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(mapModuleIcon(mod.iconKey), color: accent, size: 21),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mod.subtitle,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      if (!canPostHere) ...[
                        const SizedBox(height: 6),
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.shieldCheck, size: 13, color: Color(0xFF10B981)),
                            SizedBox(width: 5),
                            Text(
                              'Verified Admin Curated',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 52),
              child: Center(
                child: Text(
                  'No listings yet. Check back after next edge sync.',
                  style: TextStyle(
                    fontSize: 13,
                    color: isNight ? const Color(0xFF71717A) : AppTheme.dayMuted,
                  ),
                ),
              ),
            )
          else
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.imageUrl != null && item.imageUrl!.isNotEmpty) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.network(
                              item.imageUrl!.startsWith('http')
                                  ? item.imageUrl!
                                  : '${EnvConfig.apiBaseUrl}${item.imageUrl!}',
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            if (item.priceLabel != null) ...[
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.priceLabel!,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (item.subtitle != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            item.subtitle!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          item.description,
                          style: const TextStyle(fontSize: 13.5, height: 1.48),
                        ),
                        if (item.location != null || item.contactInfo != null) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              if (item.location != null)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.mapPin,
                                      size: 13,
                                      color: isNight
                                          ? const Color(0xFF71717A)
                                          : AppTheme.dayMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.location!,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              if (item.contactInfo != null)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      LucideIcons.phone,
                                      size: 13,
                                      color: isNight
                                          ? const Color(0xFF71717A)
                                          : AppTheme.dayMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      item.contactInfo!,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                        if (!item.isCurated) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () async {
                                try {
                                  final res = await ref.read(swrRepositoryProvider).reportContent(
                                        targetType: 'item',
                                        targetId: item.id,
                                        reason: 'Spam or misleading listing',
                                      );
                                  await ref.read(snapshotProvider.notifier).syncSilently();
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        res.autoHidden
                                            ? 'Listing auto-hidden for admin review.'
                                            : 'Reported (${res.reportCount}/3).',
                                      ),
                                    ),
                                  );
                                } catch (e) {
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(
                                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(LucideIcons.flag, size: 13),
                              label: const Text('Report', style: TextStyle(fontSize: 11.5)),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: canPostHere
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateItemSheet(mod, isNight),
              backgroundColor: accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(
                mod.id == 'cab_share' ? 'Post Ride' : 'Sell Item',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
    );
  }
}
