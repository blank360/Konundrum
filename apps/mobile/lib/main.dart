import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'controllers/gym_controller.dart';
import 'controllers/mode_controller.dart';
import 'controllers/snapshot_controller.dart';
import 'core/theme.dart';
import 'data/gym_storage_repository.dart';
import 'data/swr_sync_repository.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Open Hive cache & local-only gym storage synchronously before paint
  await Hive.initFlutter();
  final cacheBox = await Hive.openBox<dynamic>(SwrSyncRepository.cacheBoxName);
  final gymBox = await Hive.openBox<dynamic>(GymStorageRepository.gymBoxName);

  // 2. Initialize Firebase + App Check + Anonymous Auth in background
  //    (never blocks first paint with a loading spinner)
  unawaited(_initFirebaseSecurity());

  runApp(
    ProviderScope(
      overrides: [
        hiveBoxProvider.overrideWithValue(cacheBox),
        gymHiveBoxProvider.overrideWithValue(gymBox),
      ],
      child: const UniPulseApp(),
    ),
  );
}

Future<void> _initFirebaseSecurity() async {
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
  } catch (e) {
    // Allows offline/local-dev boot even before google-services.json is placed
    debugPrint('Firebase background init skipped/deferred: $e');
  }
}

class UniPulseApp extends ConsumerWidget {
  const UniPulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // ModeController lives ABOVE MaterialApp.router so Night Mode remains locked
    // across every route, bottom tab, and pushed module screen until Exit Night.
    final modeState = ref.watch(modeControllerProvider);
    final router = ref.watch(goRouterProvider);

    return MaterialApp.router(
      title: 'Konundrum',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.nightTheme(),
      themeMode: modeState.isNightMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: router,
    );
  }
}
