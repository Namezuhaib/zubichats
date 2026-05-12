import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zubichats/data/models/user_model.dart';
import 'package:zubichats/data/services/base_repository.dart';

class AuthRepository extends BaseRepository {
  Stream<User?> get authStateChanges => auth.authStateChanges();

  Future<UserModel> signUp({
    required String fullName,
    required String username,
    required String email,
    required String phoneNumber,
    required String password,
  }) async {
    try {
      final formattedPhoneNumber = phoneNumber.replaceAll(RegExp(r'\s+'), "");

      final phoneNumberExists = await checkPhoneExists(formattedPhoneNumber);
      if (phoneNumberExists) {
        throw 'An account with the same Phone Number already exists';
      }

      final userCredential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (userCredential.user == null) {
        throw 'Failed to create user';
      }
      final user = UserModel(
        uid: userCredential.user!.uid,
        username: username,
        fullName: fullName,
        email: email,
        phoneNumber: formattedPhoneNumber,
      );
      await saveUserData(user);
      return user;
    } catch (e) {
      log(e.toString());
      // Custom error message for email already in use
      if (e is FirebaseAuthException && e.code == 'email-already-in-use') {
        throw 'An account with this email already exists';
      }
      rethrow;
    }
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (userCredential.user == null) {
        throw 'User not found';
      }
      final userData = await getUserData(userCredential.user!.uid);
      return userData;
    } catch (e) {
      log(e.toString());
      if (e is FirebaseAuthException) {
        if (e.code == 'user-not-found') {
          throw 'No account found with this email';
        } else if (e.code == 'wrong-password') {
          throw 'Incorrect password';
        } else if (e.code == 'invalid-email') {
          throw 'Invalid email address';
        }
      }
      throw 'Login failed. Please try again.';
    }
  }

  Future<void> saveUserData(UserModel user) async {
    try {
      await firestore.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      throw 'Failed to save user data: $e';
    }
  }

  Future<void> signOut() async {
    await auth.signOut();
  }

  Future<bool> checkPhoneExists(String phoneNumber) async {
    try {
      final formattedPhoneNumber = phoneNumber.replaceAll(RegExp(r'\s+'), "");
      final querySnapshot =
          await firestore
              .collection("users")
              .where('phoneNumber', isEqualTo: formattedPhoneNumber)
              .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('Error checking phone: $e');
      return false;
    }
  }

  Future<UserModel> getUserData(String uid) async {
    try {
      final doc = await firestore.collection('users').doc(uid).get();
      if (!doc.exists) {
        throw "User data not found";
      }
      log(doc.id);
      return UserModel.fromFirestore(doc);
    } catch (e) {
      throw 'Failed to fetch user data: $e';
    }
  }
}
