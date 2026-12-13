/// All local-storage keys in one place, to avoid typos and key collisions.
abstract final class StorageKeys {
  static const String languageCode = 'language_code';
  static const String onboardingSeen = 'onboarding_seen';
  static const String authToken = 'auth_token';
  static const String authUser = 'auth_user';
  static const String profileExtras = 'profile_extras';
  static const String paymentCards = 'payment_cards';
  static const String cart = 'cart_lines';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String orderStatusSnapshot = 'order_status_snapshot';
  static const String fcmToken = 'fcm_token';
  static const String pushTopic = 'push_topic';
  static const String addresses = 'delivery_addresses';
  static const String deliverySelection = 'delivery_selection';

  /// The person chose to browse without an account.
  static const String guestMode = 'guest_mode';

  /// The dashboard's mobile settings from the last launch (JSON).
  static const String appearance = 'app_appearance';
}
