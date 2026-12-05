import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_pages.dart';
import '../../../../core/utils/json_reader.dart';

/// The signed-in customer's wishlist on the server. Calls throw an
/// `AppException` on failure.
abstract interface class WishlistRemoteDataSource {
  Future<Set<int>> fetchProductIds();

  /// Adds the product, or removes it when already there; returns whether it is
  /// in the wishlist afterwards.
  Future<bool> toggle(int productId);
}

class ApiWishlistRemoteDataSource implements WishlistRemoteDataSource {
  const ApiWishlistRemoteDataSource(this._client);

  final ApiClient _client;

  @override
  Future<Set<int>> fetchProductIds() async {
    final items = await fetchAllPages(_client, '/v1/mobile/wishlists');
    return {
      for (final item in items)
        if (JsonReader.integer(item['product_id']) > 0)
          JsonReader.integer(item['product_id']),
    };
  }

  @override
  Future<bool> toggle(int productId) async {
    final json = JsonReader.map(
      await _client.post(
        '/v1/mobile/wishlists/toggle',
        data: {'product_id': productId},
      ),
    );
    return JsonReader.boolean(json['in_wishlist']);
  }
}
