import 'dart:async';

import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:dr_jabel/features/auth/data/models/auth_session_model.dart';
import 'package:dr_jabel/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes/fake_account.dart';

class _SilentServer extends FakeAuthRemote {
  @override
  Future<AuthUserModel> fetchCurrentUser() => Completer<AuthUserModel>().future;
}

void main() {
  test(
    'a server that never answers does not hold up a signed-in launch',
    () async {
      SharedPreferences.setMockInitialValues({...signedInPrefs});
      final local = AuthLocalDataSourceImpl(await SharedPrefsStorage.create());
      final repository = AuthRepositoryImpl(
        _SilentServer(),
        local,
        restoreTimeout: const Duration(milliseconds: 20),
      );

      final result = await repository.restoreSession();

      final session = result.when(success: (s) => s, failure: (_) => null);
      expect(session?.token, fakeToken);
      expect(repository.isRestoring, isFalse);
      expect(local.readSession(), isNotNull);
    },
  );
}
