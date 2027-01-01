import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  Future<void> signIn(String email, String password) async {
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        throw Exception('Please check your internet connection.');
      }
      if (e.code == 'wrong-password' ||
          e.code == 'user-not-found' ||
          e.code == 'invalid-credential') {
        throw Exception('Incorrect email or password.');
      } else {
        throw Exception('Login failed. Please try again.');
      }
    }
  }

  Future<void> signUp(String email, String password) async {
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        throw Exception('Please check your internet connection.');
      } 
      else if (e.code == 'invalid-email') {
        throw Exception('Please enter a valid email address.');
      }
      else if (e.code == 'email-already-in-use') {
        throw Exception('This email is already in use.');
      } else if (e.code == 'weak-password') {
        throw Exception('Your password is too weak.');
      } else {
        throw Exception('Account creation failed. Please try again.');
      }
    }
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
  }

  Stream<User?> authStateChanges() {
    return FirebaseAuth.instance.authStateChanges();
  }
}