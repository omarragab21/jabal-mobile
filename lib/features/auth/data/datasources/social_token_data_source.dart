import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/error/exceptions.dart';
import '../../domain/entities/social_provider.dart';

/// The third-party side of social login.
abstract interface class SocialTokenDataSource {
  /// The Firebase ID token of an account the customer picks with [provider],
  /// or null when they close the sheet. Throws an `AppException` on failure.
  Future<String?> idToken(SocialProvider provider);
}

/// Google through the Google Sign-In SDK, Apple through Firebase's provider.
/// Firebase is only the token issuer here: the app's session is the backend's,
/// so both SDKs are signed out as soon as the token is read.
class FirebaseSocialTokenDataSource implements SocialTokenDataSource {
  const FirebaseSocialTokenDataSource();

  /// `GoogleSignIn.initialize` must run exactly once. The client ids come from
  /// `GoogleService-Info.plist` / `google-services.json`.
  static Future<void>? _googleReady;

  @override
  Future<String?> idToken(SocialProvider provider) async {
    try {
      final credential = switch (provider) {
        SocialProvider.google => await _google(),
        SocialProvider.apple => await FirebaseAuth.instance.signInWithProvider(
          AppleAuthProvider()
            ..addScope('email')
            ..addScope('name'),
        ),
      };
      final token = await credential.user?.getIdToken();
      if (token == null) throw const UnknownException();
      return token;
    } on GoogleSignInException catch (e) {
      if (isGoogleCancel(e)) return null;
      throw UnknownException(e.description ?? e.code.name);
    } on FirebaseAuthException catch (e) {
      if (_isCancel(e)) return null;
      if (e.code == 'network-request-failed') throw const NetworkException();
      throw UnknownException(e.message ?? e.code);
    } finally {
      await _signOut(provider);
    }
  }

  Future<UserCredential> _google() async {
    await (_googleReady ??= GoogleSignIn.instance.initialize());
    final account = await GoogleSignIn.instance.authenticate();
    return FirebaseAuth.instance.signInWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken),
    );
  }

  /// Android's Credential Manager reports some failures as a cancellation:
  /// an app whose SHA-1 is not registered in Firebase gets "[16] Account
  /// reauth failed" after the account is picked. Those carry a bracketed
  /// status code; closing the sheet does not. Only the latter is silent.
  @visibleForTesting
  static bool isGoogleCancel(GoogleSignInException e) =>
      e.code == GoogleSignInExceptionCode.canceled &&
      !RegExp(r'\[\d+\]').hasMatch(e.description ?? '');

  /// Closing Apple's sheet is reported under several codes; 1001 is
  /// `ASAuthorizationError.canceled`.
  static bool _isCancel(FirebaseAuthException e) =>
      const {
        'canceled',
        'web-context-canceled',
        'user-cancelled',
      }.contains(e.code) ||
      (e.message?.contains('error 1001') ?? false);

  Future<void> _signOut(SocialProvider provider) async {
    try {
      if (provider == SocialProvider.google) {
        await GoogleSignIn.instance.signOut();
      }
      await FirebaseAuth.instance.signOut();
    } on Object {
      // Nothing was signed in.
    }
  }
}
