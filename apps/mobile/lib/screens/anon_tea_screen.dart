import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../controllers/mode_controller.dart';
import '../controllers/snapshot_controller.dart';
import '../core/theme.dart';
import '../models/snapshot.dart';

class AnonTeaScreen extends ConsumerStatefulWidget {
  const AnonTeaScreen({super.key});

  @override
  ConsumerState<AnonTeaScreen> createState() => _AnonTeaScreenState();
}

class _AnonTeaScreenState extends ConsumerState<AnonTeaScreen> {
  static const _adjectives = [
    'Midnight',
    'Neon',
    'Velvet',
    'Silent',
    'Cosmic',
    'Shadow',
    'Solar',
    'Electric',
    'Lunar',
    'Crimson',
  ];
  static const _nouns = [
    'Owl',
    'Coyote',
    'Raven',
    'Fox',
    'Badger',
    'Lynx',
    'Falcon',
    'Panther',
    'Wolf',
    'Phoenix',
  ];

  final _random = Random();
  bool _sortByHot = true;
  late String _currentAlias;

  @override
  void initState() {
    super.initState();
    _currentAlias = _generateAlias();
  }

  String _generateAlias() {
    final adj = _adjectives[_random.nextInt(_adjectives.length)];
    final noun = _nouns[_random.nextInt(_nouns.length)];
    final num = 100 + _random.nextInt(899);
    return '$adj $noun #$num';
  }

  Future<void> _openSpillSheet(BuildContext context, bool isNight) async {
    final contentController = TextEditingController();
    String selectedTag = 'Campus';
    bool submitting = false;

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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Spill Anonymous Tea',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          final next = _generateAlias();
                          setState(() => _currentAlias = next);
                          setModalState(() {});
                        },
                        icon: const Icon(LucideIcons.dices, size: 16),
                        label: const Text('Re-roll'),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: isNight
                          ? AppTheme.neonPink.withValues(alpha: 0.14)
                          : const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isNight
                            ? AppTheme.neonPink.withValues(alpha: 0.35)
                            : const Color(0xFFFED7AA),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.venetianMask,
                          size: 16,
                          color: isNight ? AppTheme.neonPink : const Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$_currentAlias • Zero PII Stored',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: ['Campus', 'Hostel', 'Fest', 'Prof', 'Hack', 'Wholesome']
                        .map(
                          (tag) => ChoiceChip(
                            label: Text(tag, style: const TextStyle(fontSize: 12)),
                            selected: selectedTag == tag,
                            onSelected: (_) => setModalState(() => selectedTag = tag),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: contentController,
                    maxLines: 4,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: 'Share a campus take (no names, harassment, or spam links)...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: submitting
                          ? null
                          : () async {
                              final text = contentController.text.trim();
                              if (text.length < 8) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Write at least 8 characters.')),
                                );
                                return;
                              }
                              setModalState(() => submitting = true);
                              try {
                                await ref.read(swrRepositoryProvider).postTea(
                                      alias: _currentAlias,
                                      content: text,
                                      tag: selectedTag,
                                    );
                                await ref.read(snapshotProvider.notifier).syncSilently();
                                if (ctx.mounted) Navigator.of(ctx).pop();
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(this.context).showSnackBar(
                                    SnackBar(
                                      content: Text(e.toString().replaceFirst('Exception: ', '')),
                                    ),
                                  );
                                }
                              } finally {
                                if (ctx.mounted) setModalState(() => submitting = false);
                              }
                            },
                      icon: const Icon(LucideIcons.flame, size: 16),
                      label: Text(submitting ? 'Publishing...' : 'Spill Tea'),
                      style: FilledButton.styleFrom(
                        backgroundColor: isNight ? AppTheme.neonPink : const Color(0xFFEA580C),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _reportPost(TeaPost post) async {
    final reasons = [
      'Harassment or bullying',
      'Doxxing / Private PII shared',
      'Spam or phishing link',
      'Hate speech or unsafe content',
    ];
    String chosen = reasons.first;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Report Anonymous Tea'),
          content: RadioGroup<String>(
            groupValue: chosen,
            onChanged: (val) => setDialogState(() => chosen = val ?? chosen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: reasons
                  .map(
                    (r) => RadioListTile<String>(
                      value: r,
                      title: Text(r, style: const TextStyle(fontSize: 13)),
                    ),
                  )
                  .toList(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    try {
      final res = await ref.read(swrRepositoryProvider).reportContent(
            targetType: 'tea',
            targetId: post.id,
            reason: chosen,
          );
      await ref.read(snapshotProvider.notifier).syncSilently();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.autoHidden
                ? 'Post auto-hidden at edge and queued for moderator review.'
                : 'Report submitted (${res.reportCount}/3 before auto-hide).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNight = ref.watch(modeControllerProvider).isNightMode;
    final posts = [...ref.watch(snapshotProvider).snapshot.teaPosts];

    posts.sort((a, b) {
      if (_sortByHot) {
        final cmp = b.hotScore.compareTo(a.hotScore);
        if (cmp != 0) return cmp;
      }
      return b.createdAt.compareTo(a.createdAt);
    });

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(snapshotProvider.notifier).syncSilently(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 96),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isNight ? AppTheme.obsidianCard : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isNight ? AppTheme.obsidianBorder : AppTheme.dayBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SortSegment(
                        label: 'Hot',
                        icon: LucideIcons.flame,
                        selected: _sortByHot,
                        isNight: isNight,
                        onTap: () => setState(() => _sortByHot = true),
                      ),
                      _SortSegment(
                        label: 'Latest',
                        icon: LucideIcons.clock,
                        selected: !_sortByHot,
                        isNight: isNight,
                        onTap: () => setState(() => _sortByHot = false),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  '${posts.length} whispers',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isNight ? const Color(0xFF71717A) : AppTheme.dayMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...posts.map(
              (post) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(17),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: (isNight ? AppTheme.neonPink : const Color(0xFFEA580C))
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                post.alias,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isNight ? AppTheme.neonPink : const Color(0xFFEA580C),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '#${post.tag}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isNight ? const Color(0xFF71717A) : AppTheme.dayMuted,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => _reportPost(post),
                              icon: Icon(
                                LucideIcons.flag,
                                size: 15,
                                color: isNight ? const Color(0xFF71717A) : AppTheme.dayMuted,
                              ),
                              tooltip: 'Report post',
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        const SizedBox(height: 11),
                        Text(
                          post.content,
                          style: const TextStyle(fontSize: 14.5, height: 1.5),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _ReactionPill(
                              label: '🔥 Spill',
                              count: post.reactions.spill,
                              isNight: isNight,
                              onTap: () => _react(post.id, 'spill'),
                            ),
                            const SizedBox(width: 8),
                            _ReactionPill(
                              label: '💯 Real',
                              count: post.reactions.real,
                              isNight: isNight,
                              onTap: () => _react(post.id, 'real'),
                            ),
                            const SizedBox(width: 8),
                            _ReactionPill(
                              label: '🧢 Cap',
                              count: post.reactions.cap,
                              isNight: isNight,
                              onTap: () => _react(post.id, 'cap'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSpillSheet(context, isNight),
        backgroundColor: isNight ? AppTheme.neonPink : const Color(0xFFEA580C),
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        icon: const Icon(LucideIcons.flame, size: 18),
        label: const Text('Spill Tea', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Future<void> _react(String postId, String reaction) async {
    try {
      await ref.read(swrRepositoryProvider).reactTea(postId: postId, reaction: reaction);
      await ref.read(snapshotProvider.notifier).syncSilently();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }
}

class _SortSegment extends StatelessWidget {
  const _SortSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.isNight,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool isNight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = isNight ? AppTheme.neonPink : const Color(0xFF0F172A);
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 13.5,
              color: selected
                  ? Colors.white
                  : (isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected
                    ? Colors.white
                    : (isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReactionPill extends StatelessWidget {
  const _ReactionPill({
    required this.label,
    required this.count,
    required this.isNight,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isNight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isNight ? AppTheme.obsidianElevated : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isNight ? AppTheme.obsidianBorder : AppTheme.dayBorder,
          ),
        ),
        child: Text(
          '$label  $count',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
