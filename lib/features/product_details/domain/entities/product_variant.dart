import 'package:equatable/equatable.dart';

import '../../../home/domain/entities/product.dart';

/// One purchasable version of a product (a pack size, a colour, ...). It has
/// its own product id, price, stock and pictures.
class ProductVariant extends Equatable {
  const ProductVariant({
    required this.id,
    required this.price,
    required this.finalPrice,
    this.options = const [],
    this.images = const [],
    this.stock = 0,
    this.isActive = true,
    this.isMain = false,
  }) : assert(price >= 0 && finalPrice >= 0);

  final int id;
  final double price;
  final double finalPrice;

  /// The option values that make this version, one group each.
  final List<ProductAttribute> options;
  final List<String> images;
  final int stock;
  final bool isActive;
  final bool isMain;

  bool get hasDiscount => finalPrice < price;

  bool get inStock => isActive && stock > 0;

  /// This version's value of the group called [group]; null when it has none.
  ProductAttributeValue? valueOf(String group) {
    for (final option in options) {
      if (option.name == group && option.values.isNotEmpty) {
        return option.values.first;
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [
    id,
    price,
    finalPrice,
    options,
    images,
    stock,
    isActive,
    isMain,
  ];
}
