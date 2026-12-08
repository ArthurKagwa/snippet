import 'package:flutter/foundation.dart';

/// Sign in with Apple is offered on iOS only.
///
/// App Store guideline 4.8 requires an equivalent private sign-in option
/// wherever Google sign-in is offered. Android keeps Google and email.
bool appleSignInOffered({required TargetPlatform platform, bool web = false}) =>
    !web && platform == TargetPlatform.iOS;
