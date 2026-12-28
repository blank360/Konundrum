import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../data/swr_sync_repository.dart';
import '../models/snapshot.dart';

final hiveBoxProvider = Provider<Box<dynamic>>((ref) {
  throw UnimplementedError('hiveBoxProvider must be overridden in main()');
});

final swrRepositoryProvider = Provider<SwrSyncRepository>((ref) {
  return SwrSyncRepository(ref.watch(hiveBoxProvider));
});

class SnapshotState {
  const SnapshotState({
    required this.snapshot,
    required this.isSyncing,
    this.lastSyncError,
  });

  final SnapshotPayload snapshot;
  final bool isSyncing;
  final String? lastSyncError;

  SnapshotState copyWith({
    SnapshotPayload? snapshot,
    bool? isSyncing,
    String? lastSyncError,
  }) {
    return SnapshotState(
      snapshot: snapshot ?? this.snapshot,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncError: lastSyncError,
    );
  }
}

class SnapshotController extends Notifier<SnapshotState> {
  @override
  SnapshotState build() {
    final repo = ref.watch(swrRepositoryProvider);
    final cached = repo.readCachedSnapshotSync();

    // Schedule silent background sync without delaying initial frame paint
    Future.microtask(() => syncSilently());

    return SnapshotState(snapshot: cached, isSyncing: false);
  }

  Future<void> syncSilently() async {
    final repo = ref.read(swrRepositoryProvider);
    state = state.copyWith(isSyncing: true, lastSyncError: null);
    try {
      final updated = await repo.syncInBackground();
      if (updated != null) {
        state = state.copyWith(snapshot: updated, isSyncing: false);
      } else {
        state = state.copyWith(isSyncing: false);
      }
    } catch (e) {
      // Offline-first: keep cached UI silently active
      state = state.copyWith(isSyncing: false, lastSyncError: e.toString());
    }
  }
}

final snapshotProvider =
    NotifierProvider<SnapshotController, SnapshotState>(SnapshotController.new);
