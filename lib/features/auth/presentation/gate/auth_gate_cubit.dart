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
/// server still accepts goes straight to home, so does someone who chose to
/// browse as a guest; otherwise login.
class AuthGateCubit extends Cubit<AuthGateDestination> {
  AuthGateCubit(this._restoreSession, {bool Function()? guestChosen})
    : _guestChosen = guestChosen ?? (() => false),
      super(AuthGateDestination.checking);

  final RestoreSession _restoreSession;

  /// The person chose to browse as a guest before: no session goes to home.
  final bool Function() _guestChosen;

  Future<void> check() async {
    final result = await _restoreSession();
    if (isClosed) return;
    emit(
      result.when(
        success: (session) => session != null || _guestChosen()
            ? AuthGateDestination.home
            : AuthGateDestination.login,
        failure: (failure) => failure is UnauthorizedFailure
            ? AuthGateDestination.sessionExpired
            : AuthGateDestination.login,
      ),
    );
  }
}
