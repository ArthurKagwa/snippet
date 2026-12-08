import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../cards/apply_festive.dart';
import '../../core/app_theme.dart';
import '../../data/json_store.dart';
import '../../services/content_config_service.dart';
import '../../services/logo_client.dart';
import '../../services/remote_assets.dart';

/// Theme and wordmark resolved from Remote Config, with the built-in look
/// until the first good value arrives.
class ChromeView {
  const ChromeView({required this.theme, this.logo, this.frost = false});

  final ThemeData theme;
  final Uint8List? logo;
  final bool frost;
}

class RemoteChromeHost extends StatefulWidget {
  const RemoteChromeHost({
    super.key,
    required this.contentConfig,
    required this.store,
    required this.now,
    required this.builder,
    this.logos,
    this.decodes,
  });

  final ContentConfigService contentConfig;
  final JsonStore store;
  final DateTime Function() now;
  final LogoClient? logos;
  final Future<bool> Function(Uint8List bytes)? decodes;
  final Widget Function(BuildContext context, ChromeView view) builder;

  @override
  State<RemoteChromeHost> createState() => _RemoteChromeHostState();
}

class _RemoteChromeHostState extends State<RemoteChromeHost> {
  ThemeData _theme = AppTheme.cobaltSwipe();
  Uint8List? _logo;
  var _frost = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final config = await widget.contentConfig.load();
      if (!mounted) return;
      applyFestive(config.festive, widget.now());
      final snapshot = await RemoteAssets(
        widget.store,
        logos: widget.logos,
        now: widget.now,
        decodes: widget.decodes,
      ).resolve(config);
      if (!mounted) return;
      setState(() {
        _theme = AppTheme.forColors(snapshot.colors);
        _logo = snapshot.logo;
        _frost = snapshot.frost;
      });
    } catch (e) {
      debugPrint('Remote chrome unavailable, using the built-in theme: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(
      context,
      ChromeView(theme: _theme, logo: _logo, frost: _frost),
    );
  }
}
