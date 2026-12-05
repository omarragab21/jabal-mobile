import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/usecases/profile_use_cases.dart';

enum ProfileStatus { loading, ready, failed }

class ProfileState extends Equatable {
  const ProfileState({
    this.status = ProfileStatus.loading,
    this.profile,
    this.failure,
  });

  final ProfileStatus status;
  final UserProfile? profile;

  /// Why the profile could not be read.
  final Failure? failure;

  @override
  List<Object?> get props => [status, profile, failure];
}

/// View model of the personal information page: reads the profile from the
/// server.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._getProfile) : super(const ProfileState());

  final GetProfile _getProfile;

  Future<void> load() async {
    if (state.profile == null) emit(const ProfileState());
    final result = await _getProfile();
    if (isClosed) return;
    result.when(
      success: (profile) =>
          emit(ProfileState(status: ProfileStatus.ready, profile: profile)),
      failure: (failure) => emit(
        ProfileState(
          status: ProfileStatus.failed,
          profile: state.profile,
          failure: failure,
        ),
      ),
    );
  }

  /// Another page changed the profile: read it again.
  Future<void> reload() => load();
}
