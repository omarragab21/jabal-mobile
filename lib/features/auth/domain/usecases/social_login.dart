import '../../../../core/utils/result.dart';
import '../entities/auth_session.dart';
import '../entities/social_provider.dart';
import '../repositories/auth_repository.dart';

class SocialLogin {
  const SocialLogin(this._repository);
  final AuthRepository _repository;

  Future<Result<AuthSession?>> call(SocialProvider provider) =>
      _repository.socialLogin(provider);
}
