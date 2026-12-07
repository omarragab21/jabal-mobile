import '../../../../core/validation/string_rules.dart';
import '../../../../core/validation/validator.dart';

/// Rules for the address form. The website requires the same fields; the
/// lengths are the server's limits.
class AddressFormValidators {
  AddressFormValidators()
    : name = CompositeValidator<String>([
        const RequiredRule(),
        const MinLengthRule(2),
        const MaxLengthRule(150),
      ]),
      place = const RequiredRule(),
      details = CompositeValidator<String>([
        const RequiredRule(),
        const MaxLengthRule(1000),
      ]),
      notes = const MaxLengthRule(1000);

  /// The recipient's name.
  final Validator<String> name;

  /// The city and the area, both picked from a list.
  final Validator<String> place;

  /// Street, building number, apartment.
  final Validator<String> details;

  /// Optional delivery notes for the courier.
  final Validator<String> notes;
}
