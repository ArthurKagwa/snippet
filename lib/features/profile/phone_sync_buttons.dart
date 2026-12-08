import 'package:flutter/material.dart';

import '../../core/theme/snippet_colors.dart';
import '../../core/theme/snippet_fonts.dart';
import '../../services/auth_service.dart';
import '../../widgets/icons/google_logo.dart';
import '../../widgets/pill_button.dart';

/// "Keep your cards if you change phones" for a this-phone-only session.
class PhoneSyncButtons extends StatelessWidget {
  const PhoneSyncButtons({
    super.key,
    required this.auth,
    required this.working,
    required this.running,
    required this.onSync,
  });

  final AuthService auth;
  final bool working;
  final String? running;
  final void Function(String id, Future<AppUser?> Function(AuthService) signIn)
  onSync;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canApple = auth.supportsAppleSignIn;
    final canGoogle = auth.supportsGoogleSignIn;
    if (!canApple && !canGoogle) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canApple) ...[
          _button(
            id: 'sync-apple',
            key: const Key('profile-sync-apple'),
            label: 'Sync with Apple',
            icon: Icons.apple,
            onPressed: () =>
                onSync('sync-apple', (auth) => auth.signInWithApple()),
            colors: c,
          ),
          const SizedBox(height: 8),
        ],
        if (canGoogle) ...[
          _button(
            id: 'sync-google',
            key: const Key('profile-sync-google'),
            label: 'Sync with Google',
            leading: const GoogleLogo(),
            onPressed: () =>
                onSync('sync-google', (auth) => auth.signInWithGoogle()),
            colors: c,
          ),
          const SizedBox(height: 8),
        ],
        Text(
          'Keep your cards if you change phones.',
          textAlign: TextAlign.center,
          style: SnippetFonts.body(11, color: c.mist),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _button({
    required String id,
    required Key key,
    required String label,
    required VoidCallback onPressed,
    required SnippetColors colors,
    IconData? icon,
    Widget? leading,
  }) {
    return PillButton(
      key: key,
      label: label,
      icon: icon,
      leading: leading,
      onPressed: working ? null : onPressed,
      busy: running == id,
      background: colors.white,
      foreground: colors.ink,
      height: 50,
      labelStyle: SnippetFonts.body(14, weight: FontWeight.w600),
    );
  }
}
