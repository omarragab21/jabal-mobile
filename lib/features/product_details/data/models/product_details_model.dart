import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/media_url.dart';
import '../../../home/data/models/product_model.dart';
import '../../domain/entities/product_details.dart';
import '../../domain/entities/product_variant.dart';

/// Parses the API's product JSON into the domain [ProductDetails].
abstract final class ProductDetailsModel {
  static ProductDetails fromJson(
    Map<String, dynamic> json,
    String languageCode,
  ) {
    final (price, paid) = _prices(json);
    final category = JsonReader.map(json['category']);
    return ProductDetails(
      id: JsonReader.integer(json['id']),
      name: JsonReader.translated(json, 'name', languageCode),
      categoryId: JsonReader.integer(json['category_id'] ?? category['id']),
      categoryName: JsonReader.translated(category, 'name', languageCode),
      price: price,
      finalPrice: paid,
      description: JsonReader.translated(
        json,
        'product_description',
        languageCode,
      ),
      images: _images(json['images']),
      viewersNow: JsonReader.integer(json['viewers_now']),
      stock: JsonReader.integer(json['number']),
      isActive: JsonReader.boolean(json['is_active'], true),
      variants: [
        for (final item in JsonReader.mapList(json['variants']))
          if (JsonReader.integer(item['id']) > 0) _variant(item),
      ],
    );
  }

  static ProductVariant _variant(Map<String, dynamic> json) {
    final (price, paid) = _prices(json);
    return ProductVariant(
      id: JsonReader.integer(json['id']),
      price: price,
      finalPrice: paid,
      options: ProductModel.attributesFrom(json['attributes']),
      images: _images(json['images']),
      stock: JsonReader.integer(json['number']),
      isActive: JsonReader.boolean(json['is_active'], true),
      isMain: JsonReader.boolean(json['is_main']),
    );
  }

  /// (list price, what the customer pays). `final_price` is what is paid; a
  /// final price above the list price is bad data.
  static (double, double) _prices(Map<String, dynamic> json) {
    final price = JsonReader.decimal(json['price']);
    final paid =
        JsonReader.decimalOrNull(json['final_price']) ??
        JsonReader.decimalOrNull(json['discount_price']) ??
        price;
    final list = price < 0 ? 0.0 : price;
    return (list, paid < 0 || paid > list ? list : paid);
  }

  static List<String> _images(Object? raw) => [
    for (final image in JsonReader.mapList(raw))
      ?mediaUrl(JsonReader.stringOrNull(image['image_url'])),
  ];
}
