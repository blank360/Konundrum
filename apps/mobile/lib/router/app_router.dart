import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/anon_tea_screen.dart';
import '../screens/contacts_screen.dart';
import '../screens/explore_screen.dart';
import '../screens/gym_lab_screen.dart';
import '../screens/module_detail_screen.dart';
import '../screens/navigator_screen.dart';
import '../widgets/app_shell.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/explore',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (context, state) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/tea',
                builder: (context, state) => const AnonTeaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/navigator',
                builder: (context, state) => const NavigatorScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/contacts',
                builder: (context, state) => const ContactsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootNavigatorKey,
        path: '/module/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'cab_share';
          if (id == 'gym_nutrition') {
            return const GymLabScreen();
          }
          return ModuleDetailScreen(moduleId: id);
        },
      ),
    ],
  );
});
