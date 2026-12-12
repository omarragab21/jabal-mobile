import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../cart/domain/usecases/watch_cart_count.dart';
import '../../domain/entities/brand.dart';
import '../../domain/usecases/get_brands.dart';

enum BrandsStatus { loading, ready, failed }

class BrandsState extends Equatable {
  const BrandsState({
    this.status = BrandsStatus.loading,
    this.brands = const [],
    this.failure,
    this.cartCount = 0,
  });

  final BrandsStatus status;
  final List<Brand> brands;
  final Failure? failure;
  final int cartCount;

  BrandsState copyWith({
    BrandsStatus? status,
    List<Brand>? brands,
    Failure? Function()? failure,
    int? cartCount,
  }) => BrandsState(
    status: status ?? this.status,
    brands: brands ?? this.brands,
    failure: failure != null ? failure() : this.failure,
    cartCount: cartCount ?? this.cartCount,
  );

  @override
  List<Object?> get props => [status, brands, failure, cartCount];
}

/// View model of the brands list page.
class BrandsCubit extends Cubit<BrandsState> {
  BrandsCubit({
    required GetBrands getBrands,
    required WatchCartCount watchCartCount,
  }) : _getBrands = getBrands,
       super(const BrandsState()) {
    _cartSub = watchCartCount().listen(
      (count) => emit(state.copyWith(cartCount: count)),
    );
  }

  final GetBrands _getBrands;
  late final StreamSubscription<int> _cartSub;

  Future<void> load(String languageCode) async {
    emit(state.copyWith(status: BrandsStatus.loading, failure: () => null));
    final result = await _getBrands(languageCode);
    if (isClosed) return;
    result.when(
      success: (brands) => emit(
        state.copyWith(
          status: BrandsStatus.ready,
          brands: brands,
          failure: () => null,
        ),
      ),
      failure: (failure) => emit(
        state.copyWith(status: BrandsStatus.failed, failure: () => failure),
      ),
    );
  }

  @override
  Future<void> close() {
    _cartSub.cancel();
    return super.close();
  }
}
