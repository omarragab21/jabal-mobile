import 'package:equatable/equatable.dart';

import 'product.dart';

/// A running offer (`GET /v1/mobile/offers`): a discount, "buy X get Y free",
/// or both, on its [products]. The server answers in the app's language and
/// applies the offer to the prices; the app only shows it.
class Offer extends Equatable {
  const Offer({
    required this.id,
    required this.name,
    this.description = '',
    this.imageUrl,
    this.discountValue = 0,
    this.fixedDiscount = false,
    this.buyQuantity = 0,
    this.getQuantity = 0,
    this.endDate = '',
    this.productIds = const [],
    this.products = const [],
  });

  final int id;
  final String name;
  final String description;
  final String? imageUrl;

  /// Percent (or JOD when [fixedDiscount]); 0 when the offer has no discount.
  final double discountValue;
  final bool fixedDiscount;

  /// Both above 0 for a "buy and get" offer.
  final int buyQuantity;
  final int getQuantity;

  /// `YYYY-MM-DD`, or '' when the offer never ends.
  final String endDate;

  final List<int> productIds;
  final List<Product> products;

  bool get hasDiscount => discountValue > 0;
  bool get hasBuyGet => buyQuantity > 0 && getQuantity > 0;

  Offer withProducts(List<Product> products) => Offer(
    id: id,
    name: name,
    description: description,
    imageUrl: imageUrl,
    discountValue: discountValue,
    fixedDiscount: fixedDiscount,
    buyQuantity: buyQuantity,
    getQuantity: getQuantity,
    endDate: endDate,
    productIds: productIds,
    products: products,
  );

  @override
  List<Object?> get props => [
    id, name, description, imageUrl, discountValue, fixedDiscount,
    buyQuantity, getQuantity, endDate, productIds, products, //
  ];
}
