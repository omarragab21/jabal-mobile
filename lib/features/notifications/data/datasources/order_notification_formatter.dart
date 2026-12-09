import '../../../orders/domain/entities/order.dart';
import '../../../orders/domain/entities/order_status.dart';
import '../../domain/entities/notification_payload.dart';

/// Builds localized titles and bodies for order-related local notifications
/// without requiring a [BuildContext].
abstract final class OrderNotificationFormatter {
  static AppNotificationMessage orderReceived({
    required String orderId,
    required String orderNumber,
    required String languageCode,
  }) {
    final isAr = languageCode.toLowerCase().startsWith('ar');
    final displayNumber = orderNumber.trim().isEmpty ? orderId : orderNumber;
    return AppNotificationMessage(
      id: _notificationId('received:$orderId'),
      title: isAr ? 'تم استلام طلبك بنجاح' : 'Order Received',
      body: isAr
          ? 'تم استلام الطلب رقم #$displayNumber وجارٍ مراجعته.'
          : 'Your order #$displayNumber has been received and is being reviewed.',
      payload: NotificationPayload(
        orderId: orderId,
        kind: NotificationKind.orderReceived,
        status: OrderStatus.pending.key,
      ),
    );
  }

  static AppNotificationMessage orderStatusChanged({
    required Order order,
    required String languageCode,
  }) {
    final isAr = languageCode.toLowerCase().startsWith('ar');
    final displayNumber = order.number.trim().isEmpty ? order.id : order.number;
    final (title, body) = switch (order.status) {
      OrderStatus.completed => (
        isAr ? 'تم استلام وتسليم الطلب' : 'Order Delivered',
        isAr
            ? 'تم تسليم طلبك رقم #$displayNumber بنجاح.'
            : 'Your order #$displayNumber has been delivered successfully.',
      ),
      OrderStatus.cancelled => (
        isAr ? 'تم إلغاء الطلب' : 'Order Cancelled',
        isAr
            ? 'تم إلغاء طلبك رقم #$displayNumber.'
            : 'Your order #$displayNumber has been cancelled.',
      ),
      _ => (
        isAr ? 'تحديث حالة الطلب' : 'Order Status Updated',
        isAr
            ? 'تم تحديث حالة طلبك رقم #$displayNumber إلى: ${_statusLabel(order.status, isAr: true)}'
            : 'Your order #$displayNumber status is now: ${_statusLabel(order.status, isAr: false)}',
      ),
    };

    return AppNotificationMessage(
      id: _notificationId('status:${order.id}:${order.status.key}'),
      title: title,
      body: body,
      payload: NotificationPayload(
        orderId: order.id,
        kind: NotificationKind.orderStatusChanged,
        status: order.status.key,
      ),
    );
  }

  static String _statusLabel(OrderStatus status, {required bool isAr}) =>
      switch (status) {
        OrderStatus.pending => isAr ? 'قيد المراجعة' : 'Under review',
        OrderStatus.confirmed => isAr ? 'تم تأكيد الطلب' : 'Order confirmed',
        OrderStatus.processing => isAr ? 'قيد التجهيز' : 'Processing',
        OrderStatus.shipped => isAr ? 'تم الشحن' : 'Shipped',
        OrderStatus.inTransit => isAr ? 'الطلب في الطريق' : 'On the way',
        OrderStatus.shipping => isAr ? 'قيد التوصيل' : 'Out for delivery',
        OrderStatus.completed => isAr ? 'مكتمل' : 'Completed',
        OrderStatus.cancelled => isAr ? 'ملغي' : 'Cancelled',
        OrderStatus.failed => isAr ? 'فشل الطلب' : 'Order failed',
        OrderStatus.returned => isAr ? 'مرتجع' : 'Returned',
        OrderStatus.refunded => isAr ? 'مسترد' : 'Refunded',
      };

  static int _notificationId(String seed) => seed.hashCode & 0x7fffffff;
}
