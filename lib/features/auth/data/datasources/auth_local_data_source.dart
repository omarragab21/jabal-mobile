import 'dart:convert';

import '../../../../core/network/token_provider.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../../../core/utils/json_reader.dart';
import '../models/auth_session_model.dart';

abstract interface class AuthLocalDataSource implements TokenProvider {
  AuthSessionModel? readSession();
  Future<void> saveSession(AuthSessionModel session);
  Future<void> saveUser(AuthUserModel user);

  /// Forgets the token and everything saved for this customer.
  Future<void> clearSession();
}

/// Keeps the token and the user in SharedPreferences, through [LocalStorage].
class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  const AuthLocalDataSourceImpl(this._storage);

  final LocalStorage _storage;

  /// What belongs to the signed-in customer. The language and the
  /// "onboarding seen" flag stay.
  static const List<String> _customerKeys = [
    StorageKeys.authToken,
    StorageKeys.authUser,
    StorageKeys.profileExtras,
    StorageKeys.addresses,
    StorageKeys.deliverySelection,
    StorageKeys.cart,
    StorageKeys.paymentCards,
    StorageKeys.notificationsEnabled,
  ];

  @override
  AuthSessionModel? readSession() {
    final token = _storage.getString(StorageKeys.authToken);
    final raw = _storage.getString(StorageKeys.authUser);
    if (token == null || token.isEmpty || raw == null) return null;
    try {
      final user = AuthUserModel.tryFromJson(JsonReader.map(jsonDecode(raw)));
      return user == null ? null : AuthSessionModel(token: token, user: user);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveSession(AuthSessionModel session) async {
    // The user first: a token without its user reads as signed out.
    await saveUser(AuthUserModel.of(session.user));
    await _storage.setString(StorageKeys.authToken, session.token);
  }

  @override
  Future<void> saveUser(AuthUserModel user) =>
      _storage.setString(StorageKeys.authUser, jsonEncode(user.toJson()));

  @override
  Future<void> clearSession() async {
    for (final key in _customerKeys) {
      await _storage.remove(key);
    }
  }

  @override
  Future<String?> getAccessToken() async =>
      _storage.getString(StorageKeys.authToken);
}
