import '../../domain/entities/product_details.dart';

/// Where product pages come from.
abstract interface class ProductDetailsRemoteDataSource {
  /// Throws `NotFoundException` when there is no product [id].
  Future<ProductDetails> fetchProduct(int id, String languageCode);
}
