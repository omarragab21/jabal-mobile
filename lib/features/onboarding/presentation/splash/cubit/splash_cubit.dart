import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/get_onboarding_seen.dart';
import 'splash_state.dart';

class SplashCubit extends Cubit<SplashState> {
  SplashCubit(
    this._getOnboardingSeen, {
    this.minDuration = const Duration(seconds: 2),
    this.refreshSettings,
    this.settingsGrace = const Duration(milliseconds: 1500),
  }) : super(const SplashLoading());

  final GetOnboardingSeen _getOnboardingSeen;

  /// How long the splash stays at least (the dashboard's Mobile settings).
  final Duration minDuration;

  /// Fetches the dashboard's mobile settings (currency, loader...) while the
  /// splash shows; never throws.
  final Future<void> Function()? refreshSettings;

  /// After [minDuration], how much longer to wait for those settings before
  /// moving on anyway (they keep loading in the background).
  final Duration settingsGrace;

  /// Waits for the minimum splash time, then decides where to go:
  /// onboarding already seen/skipped -> home, otherwise -> onboarding.
  Future<void> start() async {
    final minDelay = Future<void>.delayed(minDuration);
    final settings = refreshSettings?.call();
    final result = await _getOnboardingSeen();
    await minDelay;
    if (settings != null) {
      await settings.timeout(settingsGrace, onTimeout: () {});
    }
    if (isClosed) return;

    final seen = result.when(
      success: (seen) => seen,
      // If storage can't be read, showing onboarding is the safe default.
      failure: (_) => false,
    );
    emit(
      SplashNavigate(
        seen ? SplashDestination.home : SplashDestination.onboarding,
      ),
    );
  }
}
