import 'package:flutter/widgets.dart';

import 'app_appearance.dart';
import 'appearance_controller.dart';

/// Makes the dashboard's mobile settings available to every widget, and
/// rebuilds the widgets that read them when a fresh answer arrives.
class AppearanceScope extends InheritedNotifier<AppearanceController> {
  const AppearanceScope({
    super.key,
    required AppearanceController controller,
    required super.child,
  }) : super(notifier: controller);

  /// The current settings; the built-in look when there is no scope (widget
  /// tests that pump a single page).
  static AppAppearance of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<AppearanceScope>()
          ?.notifier
          ?.value ??
      AppAppearance.defaults;
}
