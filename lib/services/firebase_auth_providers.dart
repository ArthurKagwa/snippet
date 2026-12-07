import 'package:firebase_auth/firebase_auth.dart';

import 'auth_exception.dart';

/// Apple's native provider, asking for the name and email on first sign-in.
AppleAuthProvider appleAuthProvider() => AppleAuthProvider()
  ..addScope('email')
  ..addScope('name');

bool userUsesPassword(User user) => user.providerData.any(
  (info) => info.providerId == EmailAuthProvider.PROVIDER_ID,
);

bool userUsesApple(User user) => user.providerData.any(
  (info) => info.providerId == AppleAuthProvider.PROVIDER_ID,
);

/// Apple's sheet reports cancellation as a Firebase code or as
/// AuthorizationError 1001.
bool appleAuthCanceled(FirebaseAuthException error) {
  final code = error.code.toLowerCase();
  if (code.contains('cancel')) return true;
  final message = (error.message ?? '').toLowerCase();
  return message.contains('error 1001') || message.contains('canceled the');
}

/// Apple sends the person's name only on the first authorization.
Future<void> applyAppleDisplayName(UserCredential result) async {
  final user = result.user;
  if (user == null || (user.displayName?.trim().isNotEmpty ?? false)) return;
  final profile = result.additionalUserInfo?.profile;
  if (profile == null) return;
  String? text(Object? value) => value is String ? value.trim() : null;
  final name = [
    text(profile['given_name']),
    text(profile['family_name']),
  ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
  if (name.isEmpty) return;
  await user.updateDisplayName(name);
}

/// Links an anonymous session when there is one. Null when cancelled.
Future<UserCredential?> appleSignInResult(FirebaseAuth auth) async {
  final current = auth.currentUser;
  try {
    if (current != null && current.isAnonymous) {
      try {
        return await current.linkWithProvider(appleAuthProvider());
      } on FirebaseAuthException catch (e) {
        if (appleAuthCanceled(e)) return null;
        if (e.code != 'credential-already-in-use') rethrow;
        final existing = e.credential;
        if (existing != null) return await auth.signInWithCredential(existing);
      }
    }
    return await auth.signInWithProvider(appleAuthProvider());
  } on FirebaseAuthException catch (e) {
    if (appleAuthCanceled(e)) return null;
    rethrow;
  }
}

Future<void> confirmWithApple(
  User user, {
  required String cancelMessage,
}) async {
  try {
    await user.reauthenticateWithProvider(appleAuthProvider());
  } on FirebaseAuthException catch (e) {
    if (appleAuthCanceled(e)) throw AuthException(cancelMessage);
    rethrow;
  }
}

/// Google or Apple prompt, or a password error when that is the only factor.
Future<void> confirmRecentLogin(
  User user, {
  required Future<AuthCredential?> Function() googleCredential,
}) async {
  if (userUsesPassword(user)) {
    throw const AuthException(
      'Enter your password again to delete your account.',
    );
  }
  if (userUsesApple(user)) {
    await confirmWithApple(
      user,
      cancelMessage: 'Confirm with Apple to delete your account.',
    );
    return;
  }
  final credential = await googleCredential();
  if (credential == null) {
    throw const AuthException('Confirm with Google to delete your account.');
  }
  await user.reauthenticateWithCredential(credential);
}
