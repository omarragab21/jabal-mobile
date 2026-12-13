import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/utils/result.dart';
import '../../data/datasources/wishlist_remote_data_source.dart';
import '../../domain/entities/product.dart';

/// The products the customer hearted, shared by every page that lists
/// products so a heart looks the same everywhere. The server's wishlist is the
/// truth: a tap shows at once and is undone if the server refuses it.
class FavoritesCubit extends Cubit<Set<int>> {
  FavoritesCubit(this._remote, {this.onFailure}) : super(const {});

  final WishlistRemoteDataSource _remote;

  /// Told when a change or the first read failed.
  void Function(Failure failure)? onFailure;

  /// Asked before a heart changes; false leaves it (a guest is asked to log
  /// in first, the wishlist lives on the server).
  Future<bool> Function()? canChange;

  final Set<int> _pending = {};

  /// Bumped on every sign in/out, so late answers for another account are
  /// dropped.
  int _session = 0;

  bool isFavorite(Product product) => state.contains(product.id);

  void toggle(Product product) => toggleId(product.id);

  /// Reads the wishlist of the signed-in customer.
  Future<void> load() async {
    final session = ++_session;
    _pending.clear();
    final result = await guard(_remote.fetchProductIds);
    if (isClosed || session != _session) return;
    result.when(success: emit, failure: (f) => onFailure?.call(f));
  }

  /// Forgets everything (signed out).
  void clear() {
    _session++;
    _pending.clear();
    emit(const {});
  }

  /// For pages that know a product only by its id (the product details).
  Future<void> toggleId(int productId) async {
    final gate = canChange;
    if (gate != null && !await gate()) return;
    if (isClosed) return;
    // A second tap while the first is on its way would race it.
    if (!_pending.add(productId)) return;
    final session = _session;
    final added = !state.contains(productId);
    _set(productId, added);
    final result = await guard(() => _remote.toggle(productId));
    if (isClosed || session != _session) return;
    _pending.remove(productId);
    result.when(
      success: (inWishlist) => _set(productId, inWishlist),
      failure: (failure) {
        _set(productId, !added);
        onFailure?.call(failure);
      },
    );
  }

  void _set(int id, bool favorite) {
    final ids = {...state};
    favorite ? ids.add(id) : ids.remove(id);
    emit(ids);
  }
}
