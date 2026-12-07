import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snippet/app.dart';
import 'package:snippet/data/bible_models.dart';
import 'package:snippet/data/json_library_backend.dart';
import 'package:snippet/data/json_store.dart';
import 'package:snippet/data/library_repository.dart';
import 'package:snippet/data/saved_card.dart';
import 'package:snippet/features/shell/app_shell.dart';
import 'package:snippet/services/auth_service.dart';
import 'package:snippet/services/firebase_auth_service.dart';
import 'package:snippet/services/services.dart';
import 'package:snippet/services/sign_in_platforms.dart';

import 'support/firebase_auth_stub.dart';

SavedCard _card() => SavedCard(
  id: '1',
  translationId: 'kjv',
  range: const VerseRange(bookId: 'PSA', chapter: 46, startVerse: 10),
  reference: 'Psalm 46:10',
  text: 'Be still, and know that I am God',
  styleId: 'vigil',
  variantId: 'gilt',
  savedAt: DateTime.utc(2026, 1, 2),
);

class _OptionsAuth extends LocalAuthService {
  _OptionsAuth({this.google = false, this.apple = false});

  final bool google;
  final bool apple;

  @override
  bool get supportsGoogleSignIn => google;

  @override
  bool get supportsAppleSignIn => apple;

  @override
  bool get supportsEmailSignIn => true;
}

class _AccountAuth extends LocalAuthService {
  _AccountAuth(AppUser user) : _user = user;

  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  final events = <String>[];
  AuthException? reauthError;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get authStateChanges => _changes.stream;

  @override
  bool get supportsGoogleSignIn => true;

  @override
  bool get supportsAppleSignIn => false;

  @override
  Future<void> reauthenticateForAccountDeletion() async {
    events.add('reauth');
    if (reauthError case final error?) throw error;
  }

  @override
  Future<void> deleteAccount() async {
    events.add('delete-auth');
    _user = null;
    _changes.add(null);
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
  await tester.pumpAndSettle();
}

Future<void> _boot(
  WidgetTester tester, {
  AuthService? auth,
  JsonStore? store,
  LibraryBackendFactory? libraryBackend,
}) async {
  rootBundle.clear();
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    SnippetApp(
      key: UniqueKey(),
      auth: auth,
      store: store ?? MemoryJsonStore(),
      libraryBackend: libraryBackend,
    ),
  );
  await _settle(tester);
}

void main() {
  setUp(rootBundle.clear);

  test('Apple sign-in is offered only on iOS', () {
    expect(appleSignInOffered(platform: TargetPlatform.iOS), isTrue);
    expect(
      appleSignInOffered(platform: TargetPlatform.iOS, web: true),
      isFalse,
    );
    for (final platform in TargetPlatform.values) {
      if (platform == TargetPlatform.iOS) continue;
      expect(appleSignInOffered(platform: platform), isFalse);
    }
    expect(
      FirebaseAuthService(auth: FirebaseAuthStub()).supportsAppleSignIn,
      appleSignInOffered(platform: defaultTargetPlatform, web: kIsWeb),
    );
  });

  testWidgets('iOS shows Apple above Google; Android hides Apple', (
    tester,
  ) async {
    await _boot(tester, auth: _OptionsAuth(google: true, apple: true));
    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-in')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('apple-sign-in')), findsOneWidget);
    expect(find.byKey(const Key('google-sign-in')), findsOneWidget);
    expect(find.byKey(const Key('email-sign-in')), findsOneWidget);
    expect(find.byKey(const Key('local-sign-in')), findsNothing);
    expect(
      tester.getTopLeft(find.byKey(const Key('apple-sign-in'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('google-sign-in'))).dy),
    );

    await _boot(tester, auth: _OptionsAuth(google: true, apple: false));
    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-in')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('apple-sign-in')), findsNothing);
    expect(find.byKey(const Key('google-sign-in')), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('without Google or Apple, only email and this phone show', (
    tester,
  ) async {
    await _boot(tester, auth: _OptionsAuth(google: false, apple: false));
    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-sign-in')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('apple-sign-in')), findsNothing);
    expect(find.byKey(const Key('local-sign-in')), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);
  });

  testWidgets('deleting an account confirms, clears cards, then signs out', (
    tester,
  ) async {
    final store = MemoryJsonStore();
    final auth = _AccountAuth(
      const AppUser(id: 'ada', displayName: 'Ada', email: 'ada@example.com'),
    );
    await _boot(
      tester,
      auth: auth,
      store: store,
      libraryBackend: (user) => JsonLibraryBackend(store, document: 'cards'),
    );
    final library = Services.of(tester.element(find.byType(AppShell))).library;
    await library.add(_card());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    final delete = find.byKey(const Key('profile-delete-account'));
    await tester.scrollUntilVisible(delete, 200);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    expect(find.text('Delete account and data?'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await _settle(tester);

    expect(auth.events, ['reauth', 'delete-auth']);
    expect(auth.currentUser, isNull);
    expect(await store.read('cards'), isNull);
    expect(library.cards, isEmpty);
  });

  testWidgets('cancelling confirmation keeps the account and its cards', (
    tester,
  ) async {
    final store = MemoryJsonStore();
    final auth = _AccountAuth(
      const AppUser(id: 'ada', displayName: 'Ada', email: 'ada@example.com'),
    );
    auth.reauthError = const AuthException(
      'Confirm with Google to delete your account.',
    );
    await _boot(
      tester,
      auth: auth,
      store: store,
      libraryBackend: (user) => JsonLibraryBackend(store, document: 'cards'),
    );
    final library = Services.of(tester.element(find.byType(AppShell))).library;
    await library.add(_card());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profile-button')));
    await tester.pumpAndSettle();
    final delete = find.byKey(const Key('profile-delete-account'));
    await tester.scrollUntilVisible(delete, 200);
    await tester.pumpAndSettle();
    await tester.tap(delete);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(auth.events, ['reauth']);
    expect(auth.currentUser, isNotNull);
    expect(library.cards, hasLength(1));
    expect(
      find.text('Confirm with Google to delete your account.'),
      findsOneWidget,
    );
  });
}
