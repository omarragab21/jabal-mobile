import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order.dart';
import '../../domain/usecases/orders_use_cases.dart';

enum OrdersStatus { loading, ready, failed }

enum OrdersTab { current, previous }

class OrdersState extends Equatable {
  const OrdersState({
    this.status = OrdersStatus.loading,
    this.tab = OrdersTab.current,
    this.current = const [],
    this.previous = const [],
  });

  final OrdersStatus status;
  final OrdersTab tab;
  final List<Order> current;
  final List<Order> previous;

  /// The orders of the selected tab.
  List<Order> get visible => tab == OrdersTab.current ? current : previous;

  OrdersState copyWith({
    OrdersStatus? status,
    OrdersTab? tab,
    List<Order>? current,
    List<Order>? previous,
  }) => OrdersState(
    status: status ?? this.status,
    tab: tab ?? this.tab,
    current: current ?? this.current,
    previous: previous ?? this.previous,
  );

  @override
  List<Object?> get props => [status, tab, current, previous];
}

/// View model of "my orders": both lists and the selected tab.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit({
    required GetOrders getOrders,
    Stream<void>? changes,
    this.onOrdersLoaded,
  }) : _getOrders = getOrders,
       super(const OrdersState()) {
    _changes = changes?.listen((_) => load(silent: true));
  }

  final GetOrders _getOrders;
  final void Function(List<Order> orders)? onOrdersLoaded;
  StreamSubscription<void>? _changes;

  /// A newer request makes an older, slower one irrelevant.
  int _request = 0;

  /// Loads both lists. [silent] keeps what is on screen while refreshing.
  Future<void> load({bool silent = false}) async {
    final request = ++_request;
    if (!silent) emit(state.copyWith(status: OrdersStatus.loading));
    final result = await _getOrders();
    if (isClosed || request != _request) return;
    result.when(
      success: (orders) {
        onOrdersLoaded?.call(orders);
        emit(
          state.copyWith(
            status: OrdersStatus.ready,
            current: [
              for (final order in orders)
                if (order.status.isCurrent) order,
            ],
            previous: [
              for (final order in orders)
                if (!order.status.isCurrent) order,
            ],
          ),
        );
      },
      failure: (_) {
        // A quiet refresh that fails keeps the list that is shown.
        if (!silent || state.status != OrdersStatus.ready) {
          emit(state.copyWith(status: OrdersStatus.failed));
        }
      },
    );
  }

  void selectTab(OrdersTab tab) {
    if (tab != state.tab) emit(state.copyWith(tab: tab));
  }

  @override
  Future<void> close() {
    _changes?.cancel();
    return super.close();
  }
}
