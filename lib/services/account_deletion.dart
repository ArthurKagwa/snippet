/// Deletes a signed-in account without removing data if sign-in confirmation
/// is cancelled.
///
/// [reauthenticate] runs first (password, Google, or Apple). [deleteUserData]
/// then removes saved cards, including the Firestore `users/{uid}/cards`
/// documents, while the Auth user still exists. [deleteAuthUser] deletes the
/// Firebase Auth user after that.
Future<void> deleteSignedInAccount({
  required Future<void> Function() reauthenticate,
  required Future<void> Function() deleteUserData,
  required Future<void> Function() deleteAuthUser,
}) async {
  await reauthenticate();
  await deleteUserData();
  await deleteAuthUser();
}
