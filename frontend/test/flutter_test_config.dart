import 'dart:async';

import 'package:smart_restaurant/theme/motion.dart';

/// Runs before every test file: looping animations are frozen so that
/// `pumpAndSettle` can finish.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  motionLoopEnabled = false;
  await testMain();
}
