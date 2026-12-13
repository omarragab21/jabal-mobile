import 'package:equatable/equatable.dart';

import 'product.dart';
import 'product_category.dart';

/// A titled row of products on the home page: one category and its products,
/// or a list the dashboard set (featured, newest).
class HomeSection extends Equatable {
  const HomeSection({
    required this.category,
    required this.products,
    String? title,
  }) : _title = title;

  /// Null for a list that is not one category.
  final ProductCategory? category;
  final List<Product> products;
  final String? _title;

  String get title => _title ?? category?.name ?? '';

  @override
  List<Object?> get props => [category, products, _title];
}
