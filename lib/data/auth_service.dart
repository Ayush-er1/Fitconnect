import 'package:firebase_auth/firebase_auth.dart';

import 'db.dart';
import 'models.dart';

class AuthService {
  AuthService(this._auth, this._db);
  final FirebaseAuth _auth;
  final Db _db;

  /// Last error from sending the confirmation email (shown on the verify screen).
  String? lastSendError;

  String _describe(Object e) =>
      e is FirebaseAuthException ? '${e.code}: ${e.message ?? ''}' : e.toString();

  Future<void> signIn(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  /// Only client and trainer accounts can be self-registered.
  /// Admin accounts are promoted manually in the Firebase console.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
    final user = cred.user!;
    await user.updateDisplayName(name.trim());
    await _db.createUser(UserModel(
      uid: user.uid,
      name: name.trim(),
      email: email.trim(),
      role: role,
      createdAt: DateTime.now(),
      profileComplete: role != UserRole.client,
      emailVerified: false, // set to true once the user opens the emailed link
    ));
    if (role == UserRole.trainer) {
      await _db.createTrainer(TrainerModel(uid: user.uid, name: name.trim()));
    }
    // Email a confirmation link. If sending fails (offline, rate limit) the
    // account still exists and the user can resend from the verify screen.
    try {
      await user.sendEmailVerification();
      lastSendError = null;
    } catch (e) {
      lastSendError = _describe(e);
    }
  }

  /// (Re)sends the confirmation link to the signed-in user.
  Future<void> sendVerification() async {
    final user = _auth.currentUser;
    if (user == null || user.emailVerified) return;
    try {
      await user.sendEmailVerification();
      lastSendError = null;
    } catch (e) {
      lastSendError = _describe(e);
      rethrow;
    }
  }

  /// Re-reads the account from Firebase; true once the link has been opened.
  Future<bool> refreshVerified() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    await user.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Stores the verified flag on the profile so the app lets the user in.
  Future<void> markEmailVerified() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.updateUser(uid, {'emailVerified': true});
  }

  Future<void> sendReset(String email) => _auth.sendPasswordResetEmail(email: email.trim());

  Future<void> signOut() => _auth.signOut();

  /// Google Play requires in-app account deletion. Re-authenticates first,
  /// then removes the user's data, then the auth account.
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser!;
    final cred = EmailAuthProvider.credential(email: user.email!, password: password);
    await user.reauthenticateWithCredential(cred);
    await _db.deleteUserData(user.uid);
    await user.delete();
  }
}
