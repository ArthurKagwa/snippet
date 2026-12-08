import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

class FirebaseCredentialStub extends Fake implements UserCredential {
  FirebaseCredentialStub({this.user, this.profile});

  @override
  final User? user;

  final Map<String, dynamic>? profile;

  @override
  AdditionalUserInfo? get additionalUserInfo =>
      profile == null ? null : _ProfileInfo(profile!);
}

class _ProfileInfo extends Fake implements AdditionalUserInfo {
  _ProfileInfo(this.profile);

  @override
  final Map<String, dynamic>? profile;
}
