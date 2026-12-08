import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// The remote wordmark for this frame, or null when the drawn mark is used.
class AppLogoScope extends InheritedWidget {
  const AppLogoScope({
    super.key,
    required this.bytes,
    this.frost = false,
    required super.child,
  });

  final Uint8List? bytes;

  /// The bundled frosted wordmark is showing instead of a hosted image.
  final bool frost;

  static Uint8List? bytesOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLogoScope>()?.bytes;

  static bool frostOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLogoScope>()?.frost ??
      false;

  @override
  bool updateShouldNotify(AppLogoScope old) =>
      old.bytes != bytes || old.frost != frost;
}
