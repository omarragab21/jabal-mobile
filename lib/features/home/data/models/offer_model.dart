import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/media_url.dart';
import '../../domain/entities/offer.dart';
import '../../domain/entities/product.dart';
import 'product_model.dart';

/// [Offer] parsed from `GET /v1/mobile/offers`.
class OfferModel extends Offer {
  const OfferModel({
    required super.id,
    required super.name,
    super.description,
    super.imageUrl,
    super.discountValue,
    super.fixedDiscount,
    super.buyQuantity,
    super.getQuantity,
    super.endDate,
    super.productIds,
    super.products,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json, String languageCode) {
    final type = JsonReader.string(json['offer_type'], 'discount');
    final discount = type == 'bundle'
        ? const <String, dynamic>{}
        : JsonReader.map(json['discount']);
    final rule = type == 'discount'
        ? const <String, dynamic>{}
        : JsonReader.map(json['buy_get_rule']);
    final items = JsonReader.mapList(json['items']);
    final end = JsonReader.string(json['end_date']);
    final ids = <int>[];
    final copies = <Product>[];
    for (final item in items) {
      final product = JsonReader.map(item['product']);
      final id = JsonReader.integer(item['product_id'] ?? product['id']);
      if (id <= 0) continue;
      ids.add(id);
      // The short copy inside the offer, for a product the catalogue list
      // does not carry.
      if (product.isEmpty || !JsonReader.boolean(product['is_active'], true)) {
        continue;
      }
      final image = product['primary_image'];
      copies.add(
        ProductModel.fromJson({
          ...product,
          'id': id,
          'images': [
            if (image is Map) image,
            if (image is String) {'image_url': image},
          ],
        }, languageCode),
      );
    }
    final value = JsonReader.decimal(discount['value']);
    return OfferModel(
      id: JsonReader.integer(json['id']),
      name: JsonReader.string(json['name']),
      description: JsonReader.string(json['description']),
      imageUrl: mediaUrl(JsonReader.stringOrNull(json['image'])),
      discountValue: value > 0 ? value : 0,
      fixedDiscount: discount['calculation_type'] == 'fixed',
      buyQuantity: JsonReader.integer(rule['buy_quantity']),
      getQuantity: JsonReader.integer(rule['get_quantity']),
      endDate: end.length >= 10 ? end.substring(0, 10) : '',
      productIds: ids,
      products: copies,
    );
  }

  /// The offers of [data] that customers can use now.
  static List<OfferModel> runningList(Object? data, String languageCode) => [
    for (final json in JsonReader.mapList(data))
      if (json['is_valid_now'] != false)
        OfferModel.fromJson(json, languageCode),
  ];
}
