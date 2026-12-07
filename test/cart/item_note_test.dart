import 'package:dr_jabel/core/storage/shared_prefs_storage.dart';
import 'package:dr_jabel/features/cart/data/repositories/stored_cart_repository.dart';
import 'package:dr_jabel/features/cart/domain/entities/cart_line.dart';
import 'package:dr_jabel/features/cart/domain/usecases/cart_use_cases.dart';
import 'package:dr_jabel/features/checkout/data/models/checkout_models.dart';
import 'package:dr_jabel/features/checkout/domain/entities/checkout_entities.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<StoredCartRepository> _repository() async {
  SharedPreferences.setMockInitialValues({});
  return StoredCartRepository(await SharedPrefsStorage.create());
}

void main() {
  test('a note stays with its product through quantity changes', () async {
    final cart = await _repository();
    await cart.addItem(1);
    await cart.addItem(2);
    await cart.setItemNote(1, '  gift wrap  ');
    await cart.addItem(1);
    await cart.setItemQuantity(1, 5);
    expect(await cart.getLines(), const [
      CartLine(productId: 1, quantity: 5, note: 'gift wrap'),
      CartLine(productId: 2, quantity: 1),
    ]);
    await cart.setItemNote(1, '   ');
    expect((await cart.getLines()).first.note, isEmpty);
  });

  test('a note is never longer than the server accepts', () async {
    final cart = await _repository();
    await cart.addItem(1);
    await cart.setItemNote(1, '🎁' * 600);
    final note = (await cart.getLines()).single.note;
    expect(note.runes.length, CartLine.maxNoteLength);
  });

  test('changing the version keeps both notes', () async {
    final cart = await _repository();
    await cart.addItem(1);
    await cart.addItem(2);
    await cart.setItemNote(1, 'old');
    await cart.setItemNote(2, 'new');
    await ReplaceCartItem(cart)(
      oldId: 1,
      newId: 2,
      quantity: 1,
      maxQuantity: 10,
    );
    expect(await cart.getLines(), const [
      CartLine(productId: 2, quantity: 2, note: 'new - old'),
    ]);
  });

  test('each product sends its own note as its description', () {
    final body = CheckoutModels.orderBody(
      const PlaceOrderRequest(
        lines: [
          OrderLineRequest(productId: 1, quantity: 2, note: 'gift wrap'),
          OrderLineRequest(productId: 2, quantity: 1),
        ],
        shippingAddress: 'x',
        shippingCost: 0,
      ),
    );
    expect(body['items'], [
      {'product_id': 1, 'quantity': 2, 'description': 'gift wrap'},
      {'product_id': 2, 'quantity': 1},
    ]);
  });
}
