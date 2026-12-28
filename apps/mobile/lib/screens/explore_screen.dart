import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../controllers/mode_controller.dart';
import '../controllers/snapshot_controller.dart';
import '../core/theme.dart';
import '../models/snapshot.dart';
import '../widgets/icon_mapper.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  String _query = '';
  String _dayFilter = 'all'; // 'all' | 'live' | 'essentials' | 'campus'

  bool _matchesCategory(CampusModule mod) {
    if (_dayFilter == 'all') return true;
    if (_dayFilter == 'live') return mod.isStrictlyUserWritable;
    if (_dayFilter == 'essentials') {
      return const {
        'medical_shops',
        'important_contacts',
        'places_to_eat',
        'hostel_mess',
        'pg_flatmate',
        'rental_services',
      }.contains(mod.id);
    }
    return !mod.isStrictlyUserWritable &&
        !const {
          'medical_shops',
          'important_contacts',
          'places_to_eat',
          'hostel_mess',
          'pg_flatmate',
          'rental_services',
        }.contains(mod.id);
  }

  @override
  Widget build(BuildContext context) {
    final isNight = ref.watch(modeControllerProvider).isNightMode;
    final snapshot = ref.watch(snapshotProvider).snapshot;
    final q = _query.trim().toLowerCase();

    // STRICT SEPARATION:
    // - In Night Mode: show ONLY Night-only modules (`mode == 'night'`). Day modules are hidden.
    // - In Day Mode: show ONLY Day modules (`mode == 'day'`).
    final modeModules = snapshot.modules.where((m) {
      if (m.isHidden) return false;
      if (isNight) return m.isNightOnly;
      return !m.isNightOnly;
    }).toList();

    final filtered = modeModules.where((m) {
      if (!isNight && !_matchesCategory(m)) return false;
      if (q.isEmpty) return true;
      return m.title.toLowerCase().contains(q) || m.subtitle.toLowerCase().contains(q);
    }).toList();

    if (isNight) {
      return RefreshIndicator(
        onRefresh: () => ref.read(snapshotProvider.notifier).syncSilently(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.neonPink.withValues(alpha: 0.16),
                    AppTheme.neonViolet.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.neonPink.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppTheme.neonPink.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(LucideIcons.moonStar, color: AppTheme.neonPink, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Incognito Night Mode',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Afterhours & club guestlists only. Day modules stay separated until you tap Exit Night.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFFD4D4D8),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _SearchInput(
              isNight: true,
              hint: 'Search parties, guestlists & afterhours...',
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 18),
            if (filtered.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: Text(
                    'No Night Mode modules match your search.',
                    style: TextStyle(color: Color(0xFFA1A1AA), fontSize: 13),
                  ),
                ),
              )
            else
              ...filtered.map(
                (mod) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NightModuleBannerCard(
                    module: mod,
                    entryCount: snapshot.itemsByModule[mod.id]?.length ?? 0,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // Standard Day Mode layout
    final liveStudentModules =
        filtered.where((m) => m.isStrictlyUserWritable).toList();
    final gymModule = filtered.where((m) => m.id == 'gym_nutrition').toList();
    final curatedModules =
        filtered.where((m) => !m.isStrictlyUserWritable && m.id != 'gym_nutrition').toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(snapshotProvider.notifier).syncSilently(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFEFF6FF), Color(0xFFF0FDF4)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hey there, ready for campus?',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.dayInk,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Fast offline campus tools, live rides & your private Gym Lab.',
                        style: TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SearchInput(
            isNight: false,
            hint: 'Search cabs, books, medical, PYQs...',
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterPill(
                  label: 'All',
                  selected: _dayFilter == 'all',
                  onTap: () => setState(() => _dayFilter = 'all'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Student Feeds',
                  selected: _dayFilter == 'live',
                  onTap: () => setState(() => _dayFilter = 'live'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Essentials',
                  selected: _dayFilter == 'essentials',
                  onTap: () => setState(() => _dayFilter = 'essentials'),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Academics & Campus',
                  selected: _dayFilter == 'campus',
                  onTap: () => setState(() => _dayFilter = 'campus'),
                ),
              ],
            ),
          ),
          if (gymModule.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionLabel(title: 'Personal Fitness Tool', subtitle: '100% On-Device'),
            const SizedBox(height: 10),
            ...gymModule.map(
              (mod) => InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => context.push('/module/${mod.id}'),
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF10B981).withValues(alpha: 0.12),
                        const Color(0xFF3B82F6).withValues(alpha: 0.08),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(LucideIcons.dumbbell, color: Colors.white, size: 22),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mod.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.dayInk,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              mod.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Local',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF047857),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (liveStudentModules.isNotEmpty) ...[
            const SizedBox(height: 20),
            const _SectionLabel(title: 'Community Live', subtitle: 'Open for student posts'),
            const SizedBox(height: 10),
            ...liveStudentModules.map(
              (mod) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _LiveActionRowCard(
                  module: mod,
                  count: mod.id == 'anon_tea'
                      ? snapshot.teaPosts.length
                      : (snapshot.itemsByModule[mod.id]?.length ?? 0),
                ),
              ),
            ),
          ],
          if (curatedModules.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionLabel(title: 'Campus Directory', subtitle: 'Verified & curated'),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: curatedModules.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.32,
              ),
              itemBuilder: (ctx, idx) {
                final mod = curatedModules[idx];
                return _CuratedGridTile(
                  module: mod,
                  count: snapshot.itemsByModule[mod.id]?.length ?? 0,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SearchInput extends StatelessWidget {
  const _SearchInput({
    required this.isNight,
    required this.hint,
    required this.onChanged,
  });

  final bool isNight;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 13.5,
          color: isNight ? const Color(0xFF71717A) : AppTheme.dayMuted,
        ),
        prefixIcon: Icon(
          LucideIcons.search,
          size: 18,
          color: isNight ? const Color(0xFF71717A) : AppTheme.dayMuted,
        ),
        filled: true,
        fillColor: isNight ? AppTheme.obsidianCard : Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isNight ? AppTheme.obsidianBorder : AppTheme.dayBorder,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isNight ? AppTheme.obsidianBorder : AppTheme.dayBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isNight ? AppTheme.neonPink : AppTheme.dayPrimary,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? const Color(0xFF0F172A) : AppTheme.dayBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF334155),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppTheme.dayMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _LiveActionRowCard extends StatelessWidget {
  const _LiveActionRowCard({required this.module, required this.count});

  final CampusModule module;
  final int count;

  @override
  Widget build(BuildContext context) {
    final accent = parseHexColor(module.accentColor);
    final ctaLabel = module.id == 'cab_share'
        ? '+ Post Ride'
        : (module.id == 'sell_stuff' ? '+ Sell Item' : 'Spill Tea');

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        if (module.id == 'anon_tea') {
          context.go('/tea');
        } else {
          context.push('/module/${module.id}');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.dayBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(mapModuleIcon(module.iconKey), color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    module.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.dayInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${module.subtitle} • $count active',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.dayMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                ctaLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CuratedGridTile extends StatelessWidget {
  const _CuratedGridTile({required this.module, required this.count});

  final CampusModule module;
  final int count;

  @override
  Widget build(BuildContext context) {
    final accent = parseHexColor(module.accentColor);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => context.push('/module/${module.id}'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.dayBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(mapModuleIcon(module.iconKey), color: accent, size: 18),
                ),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.dayMuted,
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  module.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.dayInk,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  module.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppTheme.dayMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NightModuleBannerCard extends StatelessWidget {
  const _NightModuleBannerCard({required this.module, required this.entryCount});

  final CampusModule module;
  final int entryCount;

  @override
  Widget build(BuildContext context) {
    final accent = parseHexColor(module.accentColor, fallback: AppTheme.neonPink);

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => context.push('/module/${module.id}'),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.obsidianCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(mapModuleIcon(module.iconKey), color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          module.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    module.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFA1A1AA),
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$entryCount curated drops',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(LucideIcons.shieldCheck, size: 13, color: Color(0xFF10B981)),
                      const SizedBox(width: 4),
                      const Text(
                        'Verified',
                        style: TextStyle(fontSize: 11, color: Color(0xFF71717A)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight, color: Color(0xFF71717A), size: 20),
          ],
        ),
      ),
    );
  }
}
