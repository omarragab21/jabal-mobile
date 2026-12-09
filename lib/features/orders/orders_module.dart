import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/datasources/orders_remote_data_source.dart';
import 'data/repositories/orders_repository_impl.dart';
import 'domain/entities/order.dart';
import 'domain/repositories/orders_repository.dart';
import 'domain/usecases/orders_use_cases.dart';
import 'presentation/cubit/order_details_cubit.dart';
import 'presentation/cubit/orders_cubit.dart';
import 'presentation/pages/order_details_page.dart';
import 'presentation/pages/orders_page.dart';
import 'presentation/widgets/home_active_orders.dart';

/// The orders feature: the lists (current and previous) and one order's page.
class OrdersModule {
  OrdersModule({
    required OrdersRemoteDataSource remote,
    Future<void> Function(BuildContext context)? openSupport,
    this.onOrdersLoaded,
    this.activeOrdersRefresh = const Duration(minutes: 1),
  }) : _repository = OrdersRepositoryImpl(remote),
       _openSupport = openSupport;

  /// How often the home delivery cards ask the server again; null never.
  final Duration? activeOrdersRefresh;

  /// Invoked whenever orders are fetched from the server (e.g. for status
  /// change notifications).
  final void Function(List<Order> orders)? onOrdersLoaded;

  final OrdersRepository _repository;
  final Future<void> Function(BuildContext context)? _openSupport;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// The orders changed on the server (one was just placed).
  void refresh() => _changes.add(null);

  /// The "my orders" tab. [onDiscoverProducts] is the empty lists' button.
  Widget page({required VoidCallback onDiscoverProducts}) => BlocProvider(
    create: (_) => OrdersCubit(
      getOrders: GetOrders(_repository),
      changes: _changes.stream,
      onOrdersLoaded: onOrdersLoaded,
    )..load(),
    child: Builder(
      builder: (pageContext) => OrdersPage(
        onOpenOrder: (order) => _openDetails(pageContext, order),
        onDiscoverProducts: onDiscoverProducts,
      ),
    ),
  );

  /// The delivery cards of the orders still on their way, for the home
  /// page under the banner. Empty when there are none.
  Widget activeOrders() => BlocProvider(
    create: (_) => OrdersCubit(
      getOrders: GetOrders(_repository),
      changes: _changes.stream,
      onOrdersLoaded: onOrdersLoaded,
    )..load(),
    child: Builder(
      builder: (context) => HomeActiveOrders(
        refreshEvery: activeOrdersRefresh,
        onOpenOrder: (order) => _openDetails(context, order),
      ),
    ),
  );

  /// Builds the Order Details screen for [orderId] (used by named routing and
  /// notification deep links).
  Widget detailsPage(String orderId) => BlocProvider(
    create: (_) => OrderDetailsCubit(
      orderId: orderId,
      getOrder: GetOrderDetails(_repository),
    )..load(),
    child: Builder(
      builder: (detailsContext) => OrderDetailsPage(
        onHelp: () => _openSupport?.call(detailsContext),
      ),
    ),
  );

  Future<void> _openDetails(BuildContext context, Order order) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => detailsPage(order.id)),
      );
}
