import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../storage/local_storage.dart';
import '../storage/storage_keys.dart';
import '../theme/app_colors.dart';
import '../utils/json_reader.dart';
import 'app_appearance.dart';

/// Holds the dashboard's mobile settings for the whole app.
///
/// On start it shows the copy kept from the last launch (so the splash screen
/// is right from the first frame), then [refresh] asks the server and keeps
/// the new answer. A failed request never changes anything: the app simply
/// keeps the last known look, or its own defaults.
class AppearanceController extends ValueNotifier<AppAppearance> {
  AppearanceController(
    this._storage, {
    required Future<Object?> Function() fetch,
    Future<void> Function(String url)? prefetchImage,
  }) : _fetch = fetch,
       _prefetchImage = prefetchImage,
       super(_readCached(_storage)) {
    _applyColor();
    addListener(_applyColor);
  }

  /// The store's colour is read all over the app as [AppColors.primary].
  void _applyColor() =>
      AppColors.primary = value.store.primaryColor ?? AppColors.brand;

  final LocalStorage _storage;

  /// Answers like `GET /v1/mobile/settings` (`{status, data: {key: value}}`).
  final Future<Object?> Function() _fetch;

  /// Downloads a picture the settings name (the splash icon) to the disk
  /// cache, so the next launch shows it from its very first frame.
  final Future<void> Function(String url)? _prefetchImage;
  Future<void>? _running;

  static AppAppearance _readCached(LocalStorageReader storage) {
    final raw = storage.getString(StorageKeys.appearance);
    if (raw == null || raw.isEmpty) return AppAppearance.defaults;
    try {
      return AppAppearance.fromSettings(JsonReader.map(jsonDecode(raw)));
    } on FormatException {
      return AppAppearance.defaults;
    }
  }

  /// Asks the server (one request at a time); never throws.
  Future<void> refresh() => _running ??= _refresh().whenComplete(() {
    _running = null;
  });

  Future<void> _refresh() async {
    try {
      final json = JsonReader.map(await _fetch());
      final picked = AppAppearance.pick(JsonReader.map(json['data']));
      value = AppAppearance.fromSettings(picked);
      await _storage.setString(StorageKeys.appearance, jsonEncode(picked));
      final logo = value.splashLogoUrl;
      if (logo != null) {
        unawaited(
          _prefetchImage?.call(logo).catchError((Object error) {
            debugPrint('Splash icon not downloaded: $error');
          }),
        );
      }
    } catch (error) {
      // Offline, a server error or a bad answer: keep what the app has.
      debugPrint('Appearance settings not refreshed: $error');
    }
  }
}
