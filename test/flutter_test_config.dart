import 'dart:async';

import 'package:dr_jabel/core/widgets/shimmer.dart';

/// Runs before every test file: shimmers hold still so `pumpAndSettle` does
/// not wait for a placeholder that never goes away.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Shimmer.animate = false;
  await testMain();
}
