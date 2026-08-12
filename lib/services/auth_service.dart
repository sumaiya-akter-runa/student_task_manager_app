import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import '../utils/constants.dart';

/// Handles all communication with Firebase Authentication.
/// Keeping this logic in one place makes it easy to swap/mock later
/// and keeps the UI layer free of Firebase-specific code.
class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Lazily-initialized Google Sign-In client. We only create this on
  /// supported platforms so the same code works on Android, iOS and Web.
  GoogleSignIn? _googleSignIn;

  GoogleSignIn _getGoogleSignIn() {
    _googleSignIn ??= GoogleSignIn(
      scopes: const ['email', 'profile'],
    );
    return _googleSignIn!;
  }

  /// Stream of auth state changes -> used to decide Login vs Home screen.
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  /// Creates a new account with email & password, then stores the user's
  /// profile document in Firestore.
  Future<UserModel> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final uid = credential.user!.uid;
    await credential.user!.updateDisplayName(name.trim());

    final newUser = UserModel.newUser(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
    );

    await _firestore
        .collection(FirestoreCollections.users)
        .doc(uid)
        .set(newUser.toMap());

    return newUser;
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final doc = await _firestore
        .collection(FirestoreCollections.users)
        .doc(credential.user!.uid)
        .get();

    if (doc.exists) {
      return UserModel.fromMap(doc.data()!);
    }

    // Fallback in case the Firestore profile document is missing.
    return UserModel.newUser(
      uid: credential.user!.uid,
      name: credential.user!.displayName ?? 'Student',
      email: credential.user!.email ?? '',
    );
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _firebaseAuth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> logout() async {
    try {
      // Also sign out from the Google account picker so the next Google
      // sign-in actually prompts for an account again.
      if (!kIsWeb) {
        await _getGoogleSignIn().signOut();
      }
    } catch (_) {/* ignore - non-fatal */}
    await _firebaseAuth.signOut();
  }

  /// Google Sign-In flow.
  ///
  /// 1. Trigger the native/web Google account picker.
  /// 2. Exchange the account for a Firebase credential.
  /// 3. Make sure a Firestore profile document exists (or create one).
  /// 4. Return the [UserModel] so the provider can update local state.
  ///
  /// Returning a [UserModel] mirrors the email/password path and ensures
  /// `AuthProvider` and the `StreamBuilder` in `AuthWrapper` see a real
  /// user — which is what fixes the "stuck on loading" problem.
  Future<UserModel> signInWithGoogle() async {
    try {
      // Trigger the Google account picker. Returns null if the user
      // cancels, which we treat as a non-error so the caller can just
      // stop loading without showing a scary message.
      final GoogleSignInAccount? googleUser = await _getGoogleSignIn().signIn();
      if (googleUser == null) {
        throw FirebaseAuthException(
          code: 'google-sign-in-cancelled',
          message: 'Google sign-in was cancelled.',
        );
      }

      final googleAuth = await googleUser.authentication;
      final idToken = googleAuth.idToken;
      final accessToken = googleAuth.accessToken;

      if ((idToken == null || idToken.isEmpty) &&
          (accessToken == null || accessToken.isEmpty)) {
        throw FirebaseAuthException(
          code: 'missing-google-credentials',
          message: 'Could not get Google credentials. Please try again.',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: accessToken,
      );

      final userCredential =
          await _firebaseAuth.signInWithCredential(credential);
      final firebaseUser = userCredential.user!;

      // Ensure a Firestore profile document exists for this user.
      final docRef = _firestore
          .collection(FirestoreCollections.users)
          .doc(firebaseUser.uid);
      final doc = await docRef.get();

      if (!doc.exists) {
        final newUser = UserModel.newUser(
          uid: firebaseUser.uid,
          name: firebaseUser.displayName ?? googleUser.displayName ?? 'Student',
          email: firebaseUser.email ?? googleUser.email,
        );
        await docRef.set({
          ...newUser.toMap(),
          'photoUrl': firebaseUser.photoURL,
        });
        return newUser.copyWith(photoUrl: firebaseUser.photoURL);
      }

      final existing = UserModel.fromMap(doc.data()!);
      // Keep photoUrl fresh if Google provides a new one.
      if (firebaseUser.photoURL != null &&
          firebaseUser.photoURL != existing.photoUrl) {
        await docRef.update({'photoUrl': firebaseUser.photoURL});
        return existing.copyWith(photoUrl: firebaseUser.photoURL);
      }
      return existing;
    } on FirebaseAuthException {
      rethrow;
    } catch (e) {
      // Convert any other error (including from google_sign_in) into a
      // FirebaseAuthException so `mapAuthError` can produce a friendly message.
      throw FirebaseAuthException(
        code: 'google-sign-in-failed',
        message: e.toString(),
      );
    }
  }

  /// Converts raw Firebase/platform errors into friendly messages.
  /// We detect the Google Sign-In developer config error and surface a
  /// clear, actionable message instead of a raw stack trace.
  String mapAuthError(Object error) {
    final raw = error.toString().toLowerCase();

    // Silent - the user just cancelled the Google account picker.
    if (raw.contains('google-sign-in-cancelled')) {
      return '';
    }

    // Google Play Services "DEVELOPER_ERROR" (ApiException: 10)
    // almost always means the SHA-1 fingerprint is missing from Firebase
    // Console, or the google-services.json is from a different project.
    if (raw.contains('api exception: 10') ||
        raw.contains('apiexception: 10') ||
        raw.contains('sign_in_failed') ||
        raw.contains('developer_error')) {
      return 'Google Sign-In is not configured for this app yet. '
          'Add the Android SHA-1 in Firebase Console, '
          'download google-services.json and rebuild.';
    }

    // Missing Google Play Services on the device.
    if (raw.contains('service_missing') ||
        raw.contains('google play services') ||
        raw.contains('play_services')) {
      return 'Google Play Services is missing or outdated on this device.';
    }

    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'This email is already registered.';
        case 'invalid-email':
          return 'The email address is invalid.';
        case 'user-not-found':
          return 'No account found for this email.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'weak-password':
          return 'Password is too weak (min 6 characters).';
        case 'network-request-failed':
          return 'Network error. Check your connection.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with the same email but '
              'different sign-in credentials.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled. Enable it in the '
              'Firebase Console under Authentication.';
        default:
          return error.message ?? 'Something went wrong. Please try again.';
      }
    }
    return 'Something went wrong. Please try again.';
  }
}
