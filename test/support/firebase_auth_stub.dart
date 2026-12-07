import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

import 'firebase_credential_stub.dart';

class FirebaseAuthStub extends Fake implements FirebaseAuth {
  User? user;
  String? resetEmail;
  FirebaseAuthException? resetError;
  FirebaseAuthException? providerError;
  Map<String, dynamic>? providerProfile;
  int signOuts = 0;
  final actions = <String>[];

  @override
  User? get currentUser => user;

  @override
  Stream<User?> userChanges() => Stream.value(user);

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    resetEmail = email;
    if (resetError case final error?) throw error;
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    user = null;
  }

  @override
  Future<UserCredential> signInWithProvider(AuthProvider provider) async {
    actions.add('sign-in-provider:${provider.providerId}');
    if (providerError case final error?) throw error;
    return FirebaseCredentialStub(user: user, profile: providerProfile);
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    actions.add('sign-in-credential:${credential.providerId}');
    return FirebaseCredentialStub(user: user);
  }
}
