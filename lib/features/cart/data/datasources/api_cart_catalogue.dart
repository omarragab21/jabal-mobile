import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/result.dart';
import '../../../home/data/models/product_model.dart';
import '../../domain/entities/cart.dart';
import '../../domain/repositories/cart_catalogue.dart';

/// The products of the cart rows, read one by one from
/// `GET /v1/mobile/products/{id}`. An answer is reused for [freshFor], so
/// tapping + / - does not read every product again.
class ApiCartCatalogue implements CartCatalogue {
  ApiCartCatalogue(this._client, {this.freshFor = const Duration(seconds: 30)});

  final ApiClient _client;
  final Duration freshFor;

  final Map<(int, String), (DateTime, CartProduct?)> _read = {};

  @override
  Future<Result<List<CartProduct>>> productsByIds(
    List<int> ids,
    String languageCode,
  ) => guard(() async {
    final products = await Future.wait([
      for (final id in ids.toSet()) _product(id, languageCode),
    ]);
    return [...products.nonNulls];
  });

  static String? _optionsLabel(ProductModel model) {
    final label = [
      for (final attribute in model.attributes)
        for (final value in attribute.values) value.name,
    ].join(' · ');
    return label.isEmpty ? null : label;
  }

  /// Null when the product is gone or no longer on sale.
  Future<CartProduct?> _product(int id, String languageCode) async {
    final key = (id, languageCode);
    if (_read[key] case (
      final at,
      final product,
    ) when DateTime.now().difference(at) < freshFor) {
      return product;
    }
    CartProduct? product;
    try {
      final json = JsonReader.map(
        await _client.get(
          '/v1/mobile/products/$id',
          headers: {'Accept-Language': languageCode},
        ),
      );
      final data = JsonReader.map(json['data'] ?? json);
      final model = ProductModel.fromJson(data, languageCode);
      if (model.id == id && model.isActive) {
        product = CartProduct(
          id: model.id,
          name: model.name,
          price: model.price,
          finalPrice: model.finalPrice,
          imageUrl: model.imageUrl,
          // Every option, so two versions of a product tell apart.
          sizeLabel: _optionsLabel(model),
          stock: model.stock,
        );
      }
    } on NotFoundException {
      product = null;
    }
    _read[key] = (DateTime.now(), product);
    return product;
  }
}
