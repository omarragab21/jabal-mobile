import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/countries/countries.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/validation/validation_error.dart';
import '../../../auth/domain/entities/phone_number.dart';
import '../../../auth/domain/validators/digit_normalizer.dart';
import '../../../auth/domain/validators/phone_number_validator.dart';
import '../../domain/usecases/profile_use_cases.dart';

class EditPhoneState extends Equatable {
  EditPhoneState({
    Country? country,
    this.numberError,
    this.sameNumber = false,
    this.busy = false,
    this.saved = false,
    this.failure,
  }) : country = country ?? Countries.defaultCountry;

  final Country country;
  final ValidationError? numberError;

  /// The typed number is the one the account already has.
  final bool sameNumber;
  final bool busy;
  final bool saved;
  final Failure? failure;

  EditPhoneState copyWith({
    Country? country,
    ValidationError? Function()? numberError,
    bool? sameNumber,
    bool? busy,
    bool? saved,
    Failure? Function()? failure,
  }) => EditPhoneState(
    country: country ?? this.country,
    numberError: numberError != null ? numberError() : this.numberError,
    sameNumber: sameNumber ?? this.sameNumber,
    busy: busy ?? this.busy,
    saved: saved ?? this.saved,
    failure: failure != null ? failure() : this.failure,
  );

  @override
  List<Object?> get props => [
    country,
    numberError,
    sameNumber,
    busy,
    saved,
    failure,
  ];
}

/// Changing the account number.
class EditPhoneCubit extends Cubit<EditPhoneState> {
  EditPhoneCubit({
    required this.currentPhone,
    required PhoneNumberValidator phoneValidator,
    required UpdatePhone updatePhone,
  }) : _phoneValidator = phoneValidator,
       _updatePhone = updatePhone,
       super(EditPhoneState());

  /// The number the account has now (E.164), if any.
  final String? currentPhone;
  final PhoneNumberValidator _phoneValidator;
  final UpdatePhone _updatePhone;

  String _text = '';
  bool _submitted = false;

  PhoneNumber get _phone => PhoneNumber(
    isoCode: state.country.isoCode,
    dialCode: state.country.dialCode,
    national: DigitNormalizer.toLatin(_text),
  );

  void countryChanged(Country country) {
    emit(
      state.copyWith(country: country, sameNumber: false, failure: () => null),
    );
    if (_submitted) {
      emit(state.copyWith(numberError: () => _phoneValidator.validate(_phone)));
    }
  }

  void numberChanged(String text) {
    _text = text;
    emit(
      state.copyWith(
        numberError: _submitted
            ? () => _phoneValidator.validate(_phone)
            : () => null,
        sameNumber: false,
        failure: () => null,
      ),
    );
  }

  Future<void> save() async {
    if (state.busy) return;
    _submitted = true;
    final error = _phoneValidator.validate(_phone);
    if (error != null) {
      emit(state.copyWith(numberError: () => error));
      return;
    }
    if (_phone.e164 == currentPhone) {
      emit(state.copyWith(sameNumber: true, numberError: () => null));
      return;
    }
    emit(state.copyWith(busy: true, failure: () => null));
    final result = await _updatePhone(_phone.e164);
    if (isClosed) return;
    result.when(
      success: (_) => emit(state.copyWith(busy: false, saved: true)),
      failure: (f) => emit(state.copyWith(busy: false, failure: () => f)),
    );
  }
}
