import 'package:equatable/equatable.dart';

/// What is stored of a cart row: a product, how many of it, and what the
/// customer wrote for it.
class CartLine extends Equatable {
  const CartLine({
    required this.productId,
    required this.quantity,
    this.note = '',
  }) : assert(quantity > 0);

  /// What the server accepts for one product's note.
  static const maxNoteLength = 500;

  /// [note] as it is stored and sent: trimmed and never too long (the server
  /// counts characters, so an emoji can be more than one).
  static String cleanNote(String note) =>
      String.fromCharCodes(note.trim().runes.take(maxNoteLength));

  final int productId;
  final int quantity;

  /// Empty when the customer wrote nothing.
  final String note;

  CartLine copyWith({int? quantity, String? note}) => CartLine(
    productId: productId,
    quantity: quantity ?? this.quantity,
    note: note ?? this.note,
  );

  @override
  List<Object?> get props => [productId, quantity, note];
}
