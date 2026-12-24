import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/device_preferences_repository.dart';
import 'solar_cycle.dart';

/// Estado reativo completo do sistema de tema + ciclo solar do Manejo Certo.
///
/// Reproduz a regra oficial de `ManejoCerto/src/core/theme/ThemeContext.tsx`:
/// - `dark` (ou `system` com aparelho escuro) fica escuro 24 h.
/// - `light` (ou `system` com aparelho claro) fica claro de dia e escurece
///   automaticamente entre o por do sol e o nascer do sol (`isSolarNightMode`).
@immutable
class SolarThemeState {
  const SolarThemeState({
    required this.preference,
    required this.platformBrightness,
    required this.solarClock,
  });

  final AppThemePreference preference;
  final Brightness platformBrightness;
  final SolarClockState solarClock;

  bool get basePrefersDark =>
      preference == AppThemePreference.dark ||
      (preference == AppThemePreference.system &&
          platformBrightness == Brightness.dark);

  bool get isSolarNightMode => !basePrefersDark && solarClock.isNightForTheme;

  Brightness get resolvedBrightness =>
      (basePrefersDark || solarClock.isNightForTheme)
          ? Brightness.dark
          : Brightness.light;

  ThemeMode get themeMode =>
      resolvedBrightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;

  Color get chromeColor =>
      solarClock.chromeColor(resolvedBrightness: resolvedBrightness);

  SolarThemeState copyWith({
    AppThemePreference? preference,
    Brightness? platformBrightness,
    SolarClockState? solarClock,
  }) {
    return SolarThemeState(
      preference: preference ?? this.preference,
      platformBrightness: platformBrightness ?? this.platformBrightness,
      solarClock: solarClock ?? this.solarClock,
    );
  }
}

class ThemeController extends Notifier<SolarThemeState> {
  Timer? _clockTimer;

  @override
  SolarThemeState build() {
    final platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final initialClock = SolarClockState.resolve();

    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => refreshSolarClock(),
    );
    ref.onDispose(() {
      _clockTimer?.cancel();
    });

    unawaited(_hydrateFromDatabase());

    return SolarThemeState(
      preference: AppThemePreference.system,
      platformBrightness: platformBrightness,
      solarClock: initialClock,
    );
  }

  Future<void> _hydrateFromDatabase() async {
    final repo = ref.read(devicePreferencesRepositoryProvider);
    final savedPref = await repo.readThemePreference();
    final savedWindow = await repo.readSolarWindow();
    final lastResolved = await repo.readLastResolvedTheme();
    if (!ref.mounted) return;
    final next = state.copyWith(
      preference: savedPref,
      solarClock: SolarClockState.resolve(window: savedWindow),
    );
    state = next;
    if (lastResolved != next.resolvedBrightness) {
      await repo.saveLastResolvedTheme(next.resolvedBrightness);
    }
  }

  Future<void> setPreference(AppThemePreference next) async {
    final nextState = state.copyWith(preference: next);
    state = nextState;
    final repo = ref.read(devicePreferencesRepositoryProvider);
    await repo.saveThemePreference(next);
    await repo.saveLastResolvedTheme(nextState.resolvedBrightness);
  }

  Future<void> updateSolarWindow(SolarWindow nextWindow) async {
    final current = state.solarClock.window;
    if (current.sunriseMin == nextWindow.sunriseMin &&
        current.sunsetMin == nextWindow.sunsetMin) {
      return;
    }
    final nextClock = SolarClockState.resolve(window: nextWindow);
    final nextState = state.copyWith(solarClock: nextClock);
    state = nextState;
    final repo = ref.read(devicePreferencesRepositoryProvider);
    await repo.saveSolarWindow(nextWindow);
    await repo.saveLastResolvedTheme(nextState.resolvedBrightness);
  }

  void updatePlatformBrightness(Brightness brightness) {
    if (state.platformBrightness == brightness) return;
    final nextState = state.copyWith(platformBrightness: brightness);
    state = nextState;
    unawaited(
      ref
          .read(devicePreferencesRepositoryProvider)
          .saveLastResolvedTheme(nextState.resolvedBrightness),
    );
  }

  void refreshSolarClock({DateTime? now}) {
    final next = SolarClockState.resolve(
      window: state.solarClock.window,
      now: now,
    );
    if (next.phase == state.solarClock.phase &&
        next.isNightForTheme == state.solarClock.isNightForTheme) {
      return;
    }
    final prevBrightness = state.resolvedBrightness;
    final nextState = state.copyWith(solarClock: next);
    state = nextState;
    if (prevBrightness != nextState.resolvedBrightness) {
      unawaited(
        ref
            .read(devicePreferencesRepositoryProvider)
            .saveLastResolvedTheme(nextState.resolvedBrightness),
      );
    }
  }
}

final themeControllerProvider =
    NotifierProvider<ThemeController, SolarThemeState>(ThemeController.new);
