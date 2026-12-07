import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/order.dart';
import '../../domain/usecases/orders_use_cases.dart';

enum OrderDetailsStatus { loading, ready, failed }

/// The collapsible cards of the details page.
enum OrderSection {
  products,
  recipient,
  summary,
  payment,
  timeline;

  /// Shown folded open, as in the design.
  static const Set<OrderSection> initiallyOpen = {...values};
}

class OrderDetailsState extends Equatable {
  const OrderDetailsState({
    this.status = OrderDetailsStatus.loading,
    this.order,
    this.open = OrderSection.initiallyOpen,
  });

  final OrderDetailsStatus status;
  final Order? order;
  final Set<OrderSection> open;

  bool isOpen(OrderSection section) => open.contains(section);

  OrderDetailsState copyWith({
    OrderDetailsStatus? status,
    Order? order,
    Set<OrderSection>? open,
  }) => OrderDetailsState(
    status: status ?? this.status,
    order: order ?? this.order,
    open: open ?? this.open,
  );

  @override
  List<Object?> get props => [status, order, open];
}

/// View model of one order's page.
class OrderDetailsCubit extends Cubit<OrderDetailsState> {
  OrderDetailsCubit({required this.orderId, required GetOrderDetails getOrder})
    : _getOrder = getOrder,
      super(const OrderDetailsState());

  final String orderId;
  final GetOrderDetails _getOrder;

  /// [silent] keeps what is on screen while refreshing.
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(status: OrderDetailsStatus.loading));
    final result = await _getOrder(orderId);
    if (isClosed) return;
    result.when(
      success: (order) =>
          emit(state.copyWith(status: OrderDetailsStatus.ready, order: order)),
      failure: (_) {
        if (!silent) emit(state.copyWith(status: OrderDetailsStatus.failed));
      },
    );
  }

  void toggle(OrderSection section) {
    final open = {...state.open};
    if (!open.remove(section)) open.add(section);
    emit(state.copyWith(open: open));
  }
}
