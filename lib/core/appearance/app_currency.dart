import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import 'app_appearance.dart';
import 'appearance_scope.dart';

/// The currency the dashboard set (Mobile settings > Currency), else the
/// app's translation (`home.currency`).
abstract final class AppCurrency {
  static String symbol(BuildContext context) {
    final appearance = AppearanceScope.of(context);
    final code = Localizations.maybeLocaleOf(context)?.languageCode ?? 'ar';
    return AppAppearance.textIn(appearance.currencySymbol, code) ??
        'home.currency'.tr(context: context);
  }

  /// [amount] is the number already written out (e.g. "25.00"); the symbol
  /// goes after it, or before it when the dashboard says so.
  static String format(BuildContext context, String amount) {
    final sign = symbol(context);
    return AppearanceScope.of(context).currencyBefore
        ? '$sign $amount'
        : '$amount $sign';
  }
}
