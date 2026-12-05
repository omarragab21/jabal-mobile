import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/usecases/restore_session.dart';

enum AuthGateDestination {
  checking,
  login,

  /// Login, because the server no longer accepts the saved session.
  sessionExpired,
  home,
}

/// Decides where to go once onboarding is out of the way: a saved session the
/// server still accepts goes straight to home, otherwise to login.
class AuthGateCubit extends Cubit<AuthGateDestination> {
  AuthGateCubit(this._restoreSession) : super(AuthGateDestination.checking);

  final RestoreSession _restoreSession;

  Future<void> check() async {
    final result = await _restoreSession();
    if (isClosed) return;
    emit(
      result.when(
        success: (session) => session == null
            ? AuthGateDestination.login
            : AuthGateDestination.home,
        failure: (failure) => failure is UnauthorizedFailure
            ? AuthGateDestination.sessionExpired
            : AuthGateDestination.login,
      ),
    );
  }
}
