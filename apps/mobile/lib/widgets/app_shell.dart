import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../controllers/mode_controller.dart';
import '../controllers/snapshot_controller.dart';
import '../core/theme.dart';
import 'waiver_modal.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modeState = ref.watch(modeControllerProvider);
    final snapshotState = ref.watch(snapshotProvider);
    final isNight = modeState.isNightMode;

    // In Night Mode, lock user on the Night feed with only the single top-right `Exit Night` button
    // and hide the Day Mode bottom navigation bar (Anon Tea, Navigator, Contacts).
    return PopScope(
      canPop: !isNight,
      child: Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isNight
                      ? const [AppTheme.neonPink, AppTheme.neonViolet]
                      : const [Color(0xFF2563EB), Color(0xFF38BDF8)],
                ),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                isNight ? LucideIcons.moonStar : LucideIcons.zap,
                color: Colors.white,
                size: 16,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isNight ? 'Konundrum' : 'Konundrum',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
              decoration: BoxDecoration(
                color: isNight
                    ? AppTheme.neonPink.withValues(alpha: 0.16)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isNight
                      ? AppTheme.neonPink.withValues(alpha: 0.35)
                      : const Color(0xFFDBEAFE),
                ),
              ),
              child: Text(
                isNight
                    ? 'NIGHT'
                    : (snapshotState.isSyncing
                        ? 'SYNCING'
                        : 'v${snapshotState.snapshot.version}'),
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: isNight ? AppTheme.neonPink : AppTheme.dayPrimary,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: isNight
                // SINGLE EXIT POINT: Only this top-right `Exit Night` button exits Night Mode
                ? FilledButton.icon(
                    onPressed: () {
                      ref.read(modeControllerProvider.notifier).exitNightMode();
                    },
                    icon: const Icon(LucideIcons.sun, size: 14),
                    label: const Text('Exit Night'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.neonPink,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  )
                : InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () async {
                      final waiver = snapshotState.snapshot.waiver;
                      final accepted = await WaiverModal.show(context, waiver);
                      if (accepted) {
                        navigationShell.goBranch(0);
                        ref
                            .read(modeControllerProvider.notifier)
                            .unlockNightMode(waiverVersion: waiver.version);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F172A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.moon, size: 14, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Night Mode',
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
      body: navigationShell,
      bottomNavigationBar: isNight
          ? null
          : Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: AppTheme.dayBorder,
                    width: 1,
                  ),
                ),
              ),
              child: NavigationBar(
                selectedIndex: navigationShell.currentIndex,
                onDestinationSelected: (idx) {
                  navigationShell.goBranch(
                    idx,
                    initialLocation: idx == navigationShell.currentIndex,
                  );
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(LucideIcons.layoutGrid),
                    label: 'Explore',
                  ),
                  NavigationDestination(
                    icon: Icon(LucideIcons.flame),
                    label: 'Anon Tea',
                  ),
                  NavigationDestination(
                    icon: Icon(LucideIcons.radar),
                    label: 'Navigator',
                  ),
                  NavigationDestination(
                    icon: Icon(LucideIcons.phoneCall),
                    label: 'Contacts',
                  ),
                ],
              ),
            ),
      ),
    );
  }
}
