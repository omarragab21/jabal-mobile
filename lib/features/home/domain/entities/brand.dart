import 'package:equatable/equatable.dart';

/// A brand (العلامة التجارية) of the catalogue. [name] is already in the
/// language the data was requested in.
class Brand extends Equatable {
  const Brand({
    required this.id,
    required this.name,
    this.logoUrl,
    this.isFeatured = false,
    this.sortOrder = 0,
  });

  final int id;
  final String name;
  final String? logoUrl;
  final bool isFeatured;
  final int sortOrder;

  @override
  List<Object?> get props => [id, name, logoUrl, isFeatured, sortOrder];
}
