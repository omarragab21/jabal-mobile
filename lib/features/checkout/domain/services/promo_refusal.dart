/// Why the server refused a discount code, read from its (English) message.
enum PromoRefusalReason {
  minimumOrder,
  expired,
  usageLimit,
  customerUsageLimit,
  notWithOffers,
  invalid,
  other,
}

class PromoRefusal {
  const PromoRefusal(this.reason, {this.amount});

  final PromoRefusalReason reason;

  /// The order's minimum, for [PromoRefusalReason.minimumOrder].
  final String? amount;

  static PromoRefusal parse(String message) {
    final text = message.toLowerCase();
    final minimum = RegExp(
      r'minimum order amount of\s*([\d,]+(?:\.\d+)?)',
    ).firstMatch(text);
    if (minimum != null) {
      return PromoRefusal(
        PromoRefusalReason.minimumOrder,
        amount: minimum.group(1),
      );
    }
    if (text.contains('combined with') || text.contains('with active offer')) {
      return const PromoRefusal(PromoRefusalReason.notWithOffers);
    }
    if (text.contains('usage limit') || text.contains('maximum usage')) {
      return PromoRefusal(
        text.contains('you have') || text.contains('already reached')
            ? PromoRefusalReason.customerUsageLimit
            : PromoRefusalReason.usageLimit,
      );
    }
    if (text.contains('expired') || text.contains('inactive')) {
      return const PromoRefusal(PromoRefusalReason.expired);
    }
    if (text.isEmpty || text.contains('invalid')) {
      return const PromoRefusal(PromoRefusalReason.invalid);
    }
    return const PromoRefusal(PromoRefusalReason.other);
  }
}
