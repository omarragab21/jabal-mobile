import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/validation/validation_error.dart';

enum LoginStatus { idle, loading, success, failure }

class LoginState extends Equatable {
  const LoginState({
    this.status = LoginStatus.idle,
    this.emailError,
    this.passwordError,
    this.failure,
  });

  final LoginStatus status;
  final ValidationError? emailError;
  final ValidationError? passwordError;
  final Failure? failure;

  bool get isLoading => status == LoginStatus.loading;

  LoginState copyWith({
    LoginStatus? status,
    ValidationError? Function()? emailError,
    ValidationError? Function()? passwordError,
    Failure? Function()? failure,
  }) => LoginState(
    status: status ?? this.status,
    emailError: emailError != null ? emailError() : this.emailError,
    passwordError: passwordError != null ? passwordError() : this.passwordError,
    failure: failure != null ? failure() : this.failure,
  );

  @override
  List<Object?> get props => [status, emailError, passwordError, failure];
}
