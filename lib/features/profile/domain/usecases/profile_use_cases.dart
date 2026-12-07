import '../../../../core/utils/result.dart';
import '../entities/user_profile.dart';
import '../repositories/profile_repository.dart';

class GetProfile {
  const GetProfile(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call() => _repository.getProfile();
}

class UpdateName {
  const UpdateName(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call(String name) => _repository.updateName(name);
}

class UpdateEmail {
  const UpdateEmail(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call(String email) =>
      _repository.updateEmail(email);
}

class UpdatePhone {
  const UpdatePhone(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call(String e164) =>
      _repository.updatePhone(e164);
}

class UpdateBirthDate {
  const UpdateBirthDate(this._repository);
  final ProfileRepository _repository;

  Future<Result<UserProfile>> call(DateTime day) =>
      _repository.updateBirthDate(day);
}
