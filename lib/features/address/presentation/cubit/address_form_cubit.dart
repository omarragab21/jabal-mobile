import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/countries/countries.dart';
import '../../../../core/validation/validation_error.dart';
import '../../../auth/domain/entities/phone_number.dart';
import '../../../auth/domain/validators/digit_normalizer.dart';
import '../../../auth/domain/validators/phone_number_validator.dart';
import '../../domain/entities/address.dart';
import '../../domain/entities/jordan_places.dart';
import '../../domain/validators/address_form_validators.dart';

/// The fields of the website's address form, in its order.
enum AddressField { name, phone, city, area, details, notes }

class AddressFormState extends Equatable {
  AddressFormState({
    this.city = '',
    this.area = '',
    this.isDefault = false,
    Country? country,
    this.errors = const {},
    this.saving = false,
    this.saved,
  }) : country = country ?? Countries.defaultCountry;

  /// Usually one of [JordanPlaces.cities]; empty until one is picked.
  final String city;

  /// One of the [city]'s areas, or empty.
  final String area;

  /// "Make this address the default".
  final bool isDefault;
  final Country country;
  final Map<AddressField, ValidationError> errors;
  final bool saving;

  /// Set once the form produced a valid [Address].
  final Address? saved;

  /// The cities the city picker offers. A city an older address holds that
  /// the list lacks stays selectable, as on the website, so editing the
  /// address never loses it.
  List<Place> get cities => _withCurrent(JordanPlaces.cities, city);

  /// The areas of [city]; none until a city is picked.
  List<Place> get areas =>
      city.isEmpty ? const [] : _withCurrent(JordanPlaces.areasOf(city), area);

  static List<Place> _withCurrent(List<Place> places, String current) =>
      current.isEmpty || places.any((p) => p.ar == current)
      ? places
      : [...places, Place(current, current)];

  AddressFormState copyWith({
    String? city,
    String? area,
    bool? isDefault,
    Country? country,
    Map<AddressField, ValidationError>? errors,
    bool? saving,
    Address? saved,
  }) => AddressFormState(
    city: city ?? this.city,
    area: area ?? this.area,
    isDefault: isDefault ?? this.isDefault,
    country: country ?? this.country,
    errors: errors ?? this.errors,
    saving: saving ?? this.saving,
    saved: saved ?? this.saved,
  );

  @override
  List<Object?> get props => [
    city,
    area,
    isDefault,
    country,
    errors,
    saving,
    saved,
  ];
}

/// The website's address form: recipient, phone, city and area, the address
/// in detail, delivery notes and whether it is the default. Builds the
/// [Address] when everything is valid.
class AddressFormCubit extends Cubit<AddressFormState> {
  AddressFormCubit({
    required AddressFormValidators validators,
    required PhoneNumberValidator phoneValidator,
    required String Function() newId,
    this.editing,
    bool makeDefault = false,
  }) : _validators = validators,
       _phoneValidator = phoneValidator,
       _newId = newId,
       super(AddressFormState()) {
    final address = editing;
    _values = {
      AddressField.name: address?.name ?? '',
      AddressField.details: address?.details ?? '',
      AddressField.notes: address?.notes ?? '',
    };
    final (country, national) = _splitPhone(address?.phone ?? '');
    _phoneText = national;
    emit(
      AddressFormState(
        city: address?.city ?? '',
        area: address?.area ?? '',
        isDefault: address?.isDefault ?? makeDefault,
        country: country,
      ),
    );
  }

  /// The address being edited; null when it is new.
  final Address? editing;
  final AddressFormValidators _validators;
  final PhoneNumberValidator _phoneValidator;
  final String Function() _newId;

  Map<AddressField, String> _values = {};
  String _phoneText = '';
  bool _submitted = false;

  /// `+962791234567` -> (Jordan, `791234567`).
  static (Country, String) _splitPhone(String e164) {
    if (!e164.startsWith('+')) return (Countries.defaultCountry, e164);
    final digits = e164.substring(1);
    final candidates = [...Countries.available]
      ..sort((a, b) => b.dialCode.length.compareTo(a.dialCode.length));
    for (final country in candidates) {
      if (digits.startsWith(country.dialCode)) {
        return (country, digits.substring(country.dialCode.length));
      }
    }
    return (Countries.defaultCountry, digits);
  }

  /// The typed number without the country code, for a prefilled field.
  String get phoneText => _phoneText;

  /// What a text field holds, for a prefilled field.
  String valueOf(AddressField field) => _values[field] ?? '';

  PhoneNumber get _phone => PhoneNumber(
    isoCode: state.country.isoCode,
    dialCode: state.country.dialCode,
    national: DigitNormalizer.toLatin(_phoneText),
  );

  void _revalidate() {
    if (_submitted) emit(state.copyWith(errors: _validate()));
  }

  void countryChanged(Country country) {
    emit(state.copyWith(country: country));
    _revalidate();
  }

  /// A new city clears the area, as on the website.
  void cityChanged(String city) {
    if (city == state.city) return;
    emit(state.copyWith(city: city, area: ''));
    _revalidate();
  }

  void areaChanged(String area) {
    emit(state.copyWith(area: area));
    _revalidate();
  }

  void defaultChanged(bool isDefault) =>
      emit(state.copyWith(isDefault: isDefault));

  void changed(AddressField field, String value) {
    if (field == AddressField.phone) {
      _phoneText = value;
    } else {
      _values[field] = value;
    }
    _revalidate();
  }

  Map<AddressField, ValidationError> _validate() {
    final errors = <AddressField, ValidationError>{};
    void check(AddressField field, ValidationError? error) {
      if (error != null) errors[field] = error;
    }

    check(
      AddressField.name,
      _validators.name.validate(valueOf(AddressField.name)),
    );
    check(AddressField.phone, _phoneValidator.validate(_phone));
    check(AddressField.city, _validators.place.validate(state.city));
    check(AddressField.area, _validators.place.validate(state.area));
    check(
      AddressField.details,
      _validators.details.validate(valueOf(AddressField.details)),
    );
    check(
      AddressField.notes,
      _validators.notes.validate(valueOf(AddressField.notes)),
    );
    return errors;
  }

  /// The server did not take the address: the form can be sent again.
  void saveFailed() => emit(
    AddressFormState(
      city: state.city,
      area: state.area,
      isDefault: state.isDefault,
      country: state.country,
    ),
  );

  void submit() {
    if (state.saving || state.saved != null) return;
    _submitted = true;
    final errors = _validate();
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors));
      return;
    }
    final address = Address(
      id: editing?.id ?? _newId(),
      name: valueOf(AddressField.name).trim(),
      details: valueOf(AddressField.details).trim(),
      phone: _phone.e164,
      city: state.city,
      area: state.area,
      notes: valueOf(AddressField.notes).trim(),
      isDefault: state.isDefault,
    );
    emit(state.copyWith(errors: const {}, saved: address));
  }
}
