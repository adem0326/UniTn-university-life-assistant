import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

abstract class PasswordResetService {
  Future<String?> resetPassword({required String email});
}

/// [Data Management - Authentication & CRUD]
/// AuthService handles user registration, login, password reset, and user session via Firebase Auth,
/// and stores user profiles in Firestore (CRUD: Create).
class AuthService implements PasswordResetService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  /// [Dart Concept: Async Function + try/catch & CRUD Create]
  /// Sign up a new user with Firebase Authentication and create their document in Firestore.
  Future<String?> signUp({
    required String email,
    required String password,
    required String fullName,
    required String university,
  }) async {
    try {
      // Async authentication call
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        // CRUD: Create user document in Firestore database
        await _firestore.collection('users').doc(credential.user!.uid).set({
          'uid': credential.user!.uid,
          'fullName': fullName,
          'email': email,
          'university': university,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      return null; // Success (no error message)
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Sign up failed';
    } catch (e) {
      return e.toString();
    }
  }

  /// [Dart Concept: Async Function + try/catch]
  /// Log in an existing user with email and password.
  Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Login failed';
    } catch (e) {
      return e.toString();
    }
  }

  /// Send a Firebase password reset email.
  @override
  Future<String?> resetPassword({required String email}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? 'Could not send the reset link';
    } catch (e) {
      return e.toString();
    }
  }

  /// Logout current user session.
  Future<void> logout() async {
    await _auth.signOut();
  }
}
