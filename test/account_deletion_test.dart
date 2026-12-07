import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snippet/services/account_deletion.dart';
import 'package:snippet/services/auth_service.dart';
import 'package:snippet/services/firebase_auth_service.dart';

import 'support/firebase_auth_stub.dart';
import 'support/firebase_user_stub.dart';
import 'support/google_sign_in_stub.dart';

void main() {
  test('deletion confirms, then removes data, then the auth user', () async {
    final steps = <String>[];
    await deleteSignedInAccount(
      reauthenticate: () async => steps.add('reauth'),
      deleteUserData: () async => steps.add('data'),
      deleteAuthUser: () async => steps.add('auth'),
    );
    expect(steps, ['reauth', 'data', 'auth']);
  });

  test('a cancelled confirmation leaves saved cards and the account', () async {
    final steps = <String>[];
    await expectLater(
      deleteSignedInAccount(
        reauthenticate: () async => throw const AuthException(
          'Confirm with Apple to delete your account.',
        ),
        deleteUserData: () async => steps.add('data'),
        deleteAuthUser: () async => steps.add('auth'),
      ),
      throwsA(
        isA<AuthException>().having(
          (error) => error.message,
          'message',
          contains('Apple'),
        ),
      ),
    );
    expect(steps, isEmpty);
  });

  test('cards are removed before the auth user, so a late auth failure can be retried', () async {
    // The coordinator still deletes data before the auth user, because
    // Firestore rules need the user to exist. A failure of the auth delete
    // happens after the cards are gone; the caller can retry the auth delete.
    final steps = <String>[];
    await expectLater(
      deleteSignedInAccount(
        reauthenticate: () async => steps.add('reauth'),
        deleteUserData: () async => steps.add('data'),
        deleteAuthUser: () async => throw StateError('auth down'),
      ),
      throwsStateError,
    );
    expect(steps, ['reauth', 'data']);
  });

  group('Firebase account deletion', () {
    late FirebaseAuthStub firebase;
    late FirebaseUserStub user;
    late GoogleSignInStub google;
    late FirebaseAuthService auth;

    setUp(() {
      user = FirebaseUserStub();
      firebase = FirebaseAuthStub()..user = user;
      google = GoogleSignInStub();
      auth = FirebaseAuthService(auth: firebase, google: google);
    });

    test('a recent sign-in deletes the user and signs out', () async {
      await auth.deleteAccount();
      expect(user.deleted, isTrue);
      expect(user.actions, ['delete']);
      expect(firebase.signOuts, 1);
      expect(auth.currentUser, isNull);
    });

    test('Google reauthenticates when the session is old', () async {
      user.provider = GoogleAuthProvider.PROVIDER_ID;
      user.deleteError = FirebaseAuthException(code: 'requires-recent-login');
      await auth.deleteAccount();
      expect(google.prompts, 1);
      expect(user.actions, ['delete', 'reauth', 'delete']);
      expect(user.deleted, isTrue);
      expect(firebase.signOuts, 1);
    });

    test('cancelling Google keeps the account', () async {
      user.provider = GoogleAuthProvider.PROVIDER_ID;
      user.deleteError = FirebaseAuthException(code: 'requires-recent-login');
      google.canceled = true;
      await expectLater(auth.deleteAccount(), throwsA(isA<AuthException>()));
      expect(user.deleted, isFalse);
      expect(user.deleteCalls, 1);
      expect(firebase.signOuts, 0);
    });

    test('Apple reauthenticates when the session is old', () async {
      user.provider = AppleAuthProvider.PROVIDER_ID;
      user.deleteError = FirebaseAuthException(code: 'requires-recent-login');
      await auth.deleteAccount();
      expect(google.prompts, 0);
      expect(user.actions, ['delete', 'reauth-provider:apple.com', 'delete']);
      expect(user.deleted, isTrue);
    });

    test('cancelling Apple keeps the account', () async {
      user.provider = AppleAuthProvider.PROVIDER_ID;
      user.deleteError = FirebaseAuthException(code: 'requires-recent-login');
      user.providerReauthError = FirebaseAuthException(code: 'canceled');
      await expectLater(
        auth.reauthenticateForAccountDeletion(),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            contains('Apple'),
          ),
        ),
      );
      expect(user.deleted, isFalse);
      expect(user.actions, ['reauth-provider:apple.com']);
    });

    test('an old email session asks for the password, not Google', () async {
      user.deleteError = FirebaseAuthException(code: 'requires-recent-login');
      await expectLater(
        auth.deleteAccount(),
        throwsA(
          isA<AuthException>().having(
            (error) => error.message,
            'message',
            contains('password'),
          ),
        ),
      );
      expect(google.prompts, 0);
      expect(user.deleted, isFalse);
      expect(firebase.signOuts, 0);
    });

    test('Apple sign-in keeps the name from the first authorization', () async {
      firebase.providerProfile = {
        'given_name': 'Ada',
        'family_name': 'Lovelace',
      };
      final signedIn = await auth.signInWithApple();
      expect(signedIn?.displayName, 'Ada Lovelace');
      expect(firebase.actions, ['sign-in-provider:apple.com']);
      expect(user.actions, ['name:Ada Lovelace']);
    });

    test('cancelling Apple sign-in returns null', () async {
      firebase.providerError = FirebaseAuthException(
        code: 'canceled',
        message: 'The user canceled the authorization attempt',
      );
      expect(await auth.signInWithApple(), isNull);
    });

    test('an anonymous session links Apple instead of replacing it', () async {
      user.anonymous = true;
      final signedIn = await auth.signInWithApple();
      expect(signedIn?.id, 'user-1');
      expect(user.actions, ['link-provider:apple.com']);
      expect(firebase.actions, isEmpty);
    });
  });
}
