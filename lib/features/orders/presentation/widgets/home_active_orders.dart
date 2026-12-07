import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../domain/entities/order.dart';
import '../cubit/orders_cubit.dart';
import 'active_order_card.dart';

/// The orders still on their way, as delivery cards under the home banner.
/// Nothing is shown while loading, on an error or when there are none.
/// One order fills the width; with more, they scroll sideways and the next
/// card peeks in.
///
/// The list is fetched again every [refreshEvery] (so a status changed from
/// the dashboard shows up) and when the app comes back to the foreground.
class HomeActiveOrders extends StatefulWidget {
  const HomeActiveOrders({
    super.key,
    required this.onOpenOrder,
    this.refreshEvery,
  });

  final ValueChanged<Order> onOpenOrder;

  /// Null: no periodic refresh (tests).
  final Duration? refreshEvery;

  @override
  State<HomeActiveOrders> createState() => _HomeActiveOrdersState();
}

class _HomeActiveOrdersState extends State<HomeActiveOrders> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reload);
    if (widget.refreshEvery case final every?) {
      _timer = Timer.periodic(every, (_) => _reload());
    }
  }

  void _reload() {
    if (mounted) context.read<OrdersCubit>().load(silent: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OrdersCubit, OrdersState>(
      builder: (context, state) {
        final orders = state.status == OrdersStatus.ready
            ? state.current
            : const <Order>[];
        if (orders.isEmpty) return const SizedBox.shrink();
        final side = 16.w;
        return Padding(
          padding: EdgeInsets.only(top: 16.h),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Design: 16 margin, 8 between cards, 32 of the next one.
              final width = orders.length == 1
                  ? constraints.maxWidth - side * 2
                  : constraints.maxWidth - side - 8.w - 32.w;
              Widget card(Order order) => SizedBox(
                width: width,
                child: ActiveOrderCard(
                  key: ValueKey('active-order-${order.id}'),
                  order: order,
                  onTap: () => widget.onOpenOrder(order),
                ),
              );
              if (orders.length == 1) {
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: side),
                  child: card(orders.single),
                );
              }
              return SingleChildScrollView(
                key: const ValueKey('active-orders-strip'),
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: side),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < orders.length; i++) ...[
                        if (i > 0) SizedBox(width: 8.w),
                        card(orders[i]),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
