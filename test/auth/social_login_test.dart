import 'package:dr_jabel/core/error/exceptions.dart';
import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/features/auth/data/datasources/api_auth_remote_data_source.dart';
import 'package:dr_jabel/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:dr_jabel/features/auth/data/datasources/social_token_data_source.dart';
import 'package:dr_jabel/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:dr_jabel/core/error/failures.dart';
import 'package:dr_jabel/features/auth/domain/entities/social_provider.dart';
import 'package:dr_jabel/features/auth/domain/usecases/login.dart';
import 'package:dr_jabel/features/auth/domain/usecases/social_login.dart';
import 'package:dr_jabel/features/auth/domain/validators/auth_validation.dart';
import 'package:dr_jabel/features/auth/data/validators/lib_phone_number_validator.dart';
import 'package:dr_jabel/features/auth/presentation/login/login_cubit.dart';
import 'package:dr_jabel/features/auth/presentation/login/login_state.dart';
import 'package:google_sign_in/google_sign_in.dart';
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

  group('Google on Android', () {
    GoogleSignInException canceled(String? description) =>
        GoogleSignInException(
          code: GoogleSignInExceptionCode.canceled,
          description: description,
        );

    test('closing the sheet stays silent', () {
      expect(
        FirebaseSocialTokenDataSource.isGoogleCancel(
          canceled('activity is cancelled by the user.'),
        ),
        isTrue,
      );
      expect(
        FirebaseSocialTokenDataSource.isGoogleCancel(canceled(null)),
        isTrue,
      );
    });

    test('an unregistered SHA-1 reported as "canceled" is an error', () {
      expect(
        FirebaseSocialTokenDataSource.isGoogleCancel(
          canceled('[16] Account reauth failed.'),
        ),
        isFalse,
      );
      expect(
        FirebaseSocialTokenDataSource.isGoogleCancel(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError,
          ),
        ),
        isFalse,
      );
    });
  });

  test('the login screen gets a social sign-in failure to show', () async {
    final (repository, _) = await _repository(
      _Tokens(
        null,
        error: const UnknownException('[16] Account reauth failed.'),
      ),
    );
    final cubit = LoginCubit(
      Login(repository),
      SocialLogin(repository),
      AuthValidation(phone: const LibPhoneNumberValidator()),
    );
    await cubit.socialSubmit(SocialProvider.google);
    expect(cubit.state.status, LoginStatus.failure);
    expect(cubit.state.failure, isA<SocialSignInFailure>());
    await cubit.close();
  });
}
