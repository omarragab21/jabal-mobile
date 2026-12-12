import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/features/auth/data/datasources/api_auth_remote_data_source.dart';
import 'package:dr_jabel/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:dr_jabel/features/auth/data/datasources/social_token_data_source.dart';
import 'package:dr_jabel/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dr_jabel/features/auth/domain/entities/social_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';
import '../fakes/fake_api_client.dart';

class _Tokens implements SocialTokenDataSource {
  _Tokens(this.token, {this.error});

  final String? token;
  final AppException? error;

  @override
  Future<String?> idToken(SocialProvider provider) async {
    if (error case final e?) throw e;
    return token;
  }
}

Future<(AuthRepositoryImpl, AuthLocalDataSource)> _repository(
  SocialTokenDataSource tokens,
) async {
  SharedPreferences.setMockInitialValues({});
  final local = AuthLocalDataSourceImpl(await SharedPrefsStorage.create());
  return (AuthRepositoryImpl(FakeAuthRemote(), local, social: tokens), local);
}

void main() {
  test('the Firebase token goes to /v1/auth/social-login', () async {
    final client = FakeApiClient(
      (_) => {
        'token': 't1',
        'user': {'id': 1, 'name': 'Q', 'email': 'q@example.com'},
      },
    );
    await ApiAuthRemoteDataSource(
      client,
    ).socialLogin(provider: SocialProvider.apple, idToken: 'firebase-token');

    expect(client.calls.single.path, '/v1/auth/social-login');
    expect(client.calls.single.data, {
      'id_token': 'firebase-token',
      'provider': 'apple',
      'device_name': 'dr_jabel_mobile',
    });
  });

  test('a social sign-in saves the session', () async {
    final (repository, local) = await _repository(_Tokens('firebase-token'));
    await repository.socialLogin(SocialProvider.google);
    expect(local.readSession()?.token, fakeToken);
  });

  test(
    'closing the provider sheet is neither a session nor a failure',
    () async {
      final (repository, local) = await _repository(_Tokens(null));
      final result = await repository.socialLogin(SocialProvider.google);
      expect(
        result.when(success: (s) => s == null, failure: (_) => false),
        isTrue,
      );
      expect(local.readSession(), isNull);
    },
  );

  test('a provider error is a failure', () async {
    final (repository, local) = await _repository(
      _Tokens(null, error: const NetworkException()),
    );
    final result = await repository.socialLogin(SocialProvider.google);
    expect(result.when(success: (_) => false, failure: (_) => true), isTrue);
    expect(local.readSession(), isNull);
  });
}
