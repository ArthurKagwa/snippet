import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// The remote wordmark for this frame, or null when the drawn mark is used.
class AppLogoScope extends InheritedWidget {
  const AppLogoScope({super.key, required this.bytes, required super.child});

  final Uint8List? bytes;

  static Uint8List? bytesOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLogoScope>()?.bytes;

  @override
  bool updateShouldNotify(AppLogoScope old) => old.bytes != bytes;
}
