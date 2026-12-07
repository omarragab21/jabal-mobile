import '../../../../core/utils/result.dart';
import '../entities/cart.dart';
import '../entities/cart_line.dart';
import '../repositories/cart_catalogue.dart';
import '../repositories/cart_repository.dart';

/// The cart's rows, live.
class WatchCartLines {
  const WatchCartLines(this._repository);
  final CartRepository _repository;

  Stream<List<CartLine>> call() => _repository.watchLines();
}

/// The cart's rows as they are now.
class GetCartLines {
  const GetCartLines(this._repository);
  final CartRepository _repository;

  Future<List<CartLine>> call() => _repository.getLines();
}

/// Joins cart [lines] with their products. A row whose product no longer
/// exists is left out.
class GetCart {
  const GetCart(this._catalogue);
  final CartCatalogue _catalogue;

  Future<Result<Cart>> call(List<CartLine> lines, String languageCode) async {
    if (lines.isEmpty) return const Success(Cart.empty());
    final result = await _catalogue.productsByIds([
      for (final line in lines) line.productId,
    ], languageCode);
    return result.when(
      success: (products) {
        final byId = {for (final p in products) p.id: p};
        return Success(
          Cart([
            for (final line in lines)
              if (byId[line.productId] case final product?)
                CartItem(
                  product: product,
                  quantity: line.quantity,
                  note: line.note,
                ),
          ]),
        );
      },
      failure: Err.new,
    );
  }
}

class RemoveFromCart {
  const RemoveFromCart(this._repository);
  final CartRepository _repository;

  Future<void> call(int productId) => _repository.removeItem(productId);
}

/// Writes what the customer wants said about one product of the cart.
class SetCartItemNote {
  const SetCartItemNote(this._repository);
  final CartRepository _repository;

  Future<void> call(int productId, String note) =>
      _repository.setItemNote(productId, note);
}

/// Turns a cart row into another version of the product. A row the new version
/// already has is merged, never beyond [maxQuantity], and no note is lost.
class ReplaceCartItem {
  const ReplaceCartItem(this._repository);
  final CartRepository _repository;

  Future<void> call({
    required int oldId,
    required int newId,
    required int quantity,
    required int maxQuantity,
  }) async {
    var total = quantity;
    var oldNote = '';
    var newNote = '';
    for (final line in await _repository.getLines()) {
      if (line.productId == newId) {
        total += line.quantity;
        newNote = line.note;
      } else if (line.productId == oldId) {
        oldNote = line.note;
      }
    }
    await _repository.setItemQuantity(
      newId,
      total > maxQuantity ? maxQuantity : total,
    );
    if (oldId == newId) return;
    final note = {newNote, oldNote}.where((n) => n.isNotEmpty).join(' - ');
    if (note != newNote) await _repository.setItemNote(newId, note);
    await _repository.removeItem(oldId);
  }
}

class ClearCart {
  const ClearCart(this._repository);
  final CartRepository _repository;

  Future<void> call() => _repository.clear();
}
