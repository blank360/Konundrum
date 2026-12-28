import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppModeState {
  const AppModeState({
    required this.isNightMode,
    required this.waiverAcceptedVersion,
  });

  final bool isNightMode;
  final int waiverAcceptedVersion;

  AppModeState copyWith({
    bool? isNightMode,
    int? waiverAcceptedVersion,
  }) {
    return AppModeState(
      isNightMode: isNightMode ?? this.isNightMode,
      waiverAcceptedVersion: waiverAcceptedVersion ?? this.waiverAcceptedVersion,
    );
  }
}

/// Top-level ModeController sitting ABOVE MaterialApp.router.
/// Guarantees Night Mode stays locked across all routes and tabs
/// until the user explicitly taps the single `Exit Night` button.
class ModeController extends Notifier<AppModeState> {
  @override
  AppModeState build() => const AppModeState(
        isNightMode: false,
        waiverAcceptedVersion: 0,
      );

  void unlockNightMode({required int waiverVersion}) {
    state = state.copyWith(
      isNightMode: true,
      waiverAcceptedVersion: waiverVersion,
    );
  }

  /// Single exit point back to Standard Day Mode.
  void exitNightMode() {
    state = state.copyWith(isNightMode: false);
  }
}

final modeControllerProvider =
    NotifierProvider<ModeController, AppModeState>(ModeController.new);
