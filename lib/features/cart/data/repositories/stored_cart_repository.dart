import 'dart:async';
import 'dart:convert';

import '../../../../core/storage/local_storage.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../../../core/utils/json_reader.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/repositories/cart_repository.dart';

/// The cart kept on the device (the backend has no cart): only product ids,
/// quantities and notes, so names and prices are always the server's.
class StoredCartRepository implements CartRepository {
  StoredCartRepository(this._storage);

  final LocalStorage _storage;
  final StreamController<List<CartLine>> _changes =
      StreamController<List<CartLine>>.broadcast();

  /// Rows in the order they were added; unreadable ones are skipped.
  List<CartLine> _read() {
    final raw = _storage.getString(StorageKeys.cart);
    if (raw == null) return const [];
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return const [];
    }
    return [
      for (final item in JsonReader.mapList(decoded))
        if (JsonReader.integer(item['id']) > 0 &&
            JsonReader.integer(item['quantity']) > 0)
          CartLine(
            productId: JsonReader.integer(item['id']),
            quantity: JsonReader.integer(item['quantity']),
            note: JsonReader.string(item['note']),
          ),
    ];
  }

  Future<void> _write(List<CartLine> lines) async {
    final write = lines.isEmpty
        ? _storage.remove(StorageKeys.cart)
        : _storage.setString(
            StorageKeys.cart,
            jsonEncode([
              for (final line in lines)
                {
                  'id': line.productId,
                  'quantity': line.quantity,
                  if (line.note.isNotEmpty) 'note': line.note,
                },
            ]),
          );
    await write;
    _changes.add(lines);
  }

  /// Tells listeners to read again (the stored cart was removed from outside,
  /// on sign out).
  void reload() => _changes.add(_read());

  /// The current rows first, then every change. Each listener subscribes to
  /// the changes in the same step it gets the current rows, so an add right
  /// after `listen` is never missed.
  @override
  Stream<List<CartLine>> watchLines() {
    late final StreamController<List<CartLine>> controller;
    StreamSubscription<List<CartLine>>? changes;
    controller = StreamController<List<CartLine>>(
      onListen: () {
        controller.add(_read());
        changes = _changes.stream.listen(controller.add);
      },
      onCancel: () => changes?.cancel(),
    );
    return controller.stream;
  }

  @override
  Future<List<CartLine>> getLines() async => _read();

  @override
  Stream<int> watchItemCount() => watchLines().map(
    (lines) => lines.fold(0, (sum, line) => sum + line.quantity),
  );

  @override
  Future<void> addItem(int productId, {int quantity = 1}) {
    assert(quantity > 0);
    final lines = _read();
    final exists = lines.any((l) => l.productId == productId);
    return _write([
      for (final line in lines)
        line.productId == productId
            ? line.copyWith(quantity: line.quantity + quantity)
            : line,
      if (!exists) CartLine(productId: productId, quantity: quantity),
    ]);
  }

  @override
  Future<void> setItemQuantity(int productId, int quantity) {
    assert(quantity > 0);
    final lines = _read();
    final exists = lines.any((l) => l.productId == productId);
    return _write([
      for (final line in lines)
        line.productId == productId ? line.copyWith(quantity: quantity) : line,
      if (!exists) CartLine(productId: productId, quantity: quantity),
    ]);
  }

  @override
  Future<void> setItemNote(int productId, String note) async {
    final lines = _read();
    if (!lines.any((l) => l.productId == productId)) return;
    final clean = CartLine.cleanNote(note);
    await _write([
      for (final line in lines)
        line.productId == productId ? line.copyWith(note: clean) : line,
    ]);
  }

  @override
  Future<void> removeItem(int productId) async {
    final lines = _read();
    if (!lines.any((l) => l.productId == productId)) return;
    await _write([
      for (final line in lines)
        if (line.productId != productId) line,
    ]);
  }

  @override
  Future<void> clear() async {
    if (_read().isEmpty) return;
    await _write(const []);
  }
}
