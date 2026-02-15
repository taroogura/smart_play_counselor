import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Use a getter for GoogleSignIn to allow for platform-specific customization if needed
  late final GoogleSignIn _googleSignIn = GoogleSignIn(
    // On Web, you can provide the clientId here if known, but let's keep it default
    // to avoid the immediate crash and see if we can catch it later.
  );

  // Stream of auth changes
  Stream<User?> get user => _auth.authStateChanges();

  // Sign in with Google
  Future<User?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // More reliable for Web: Use Firebase's signInWithPopup
        final GoogleAuthProvider googleProvider = GoogleAuthProvider();
        final UserCredential userCredential = await _auth.signInWithPopup(googleProvider);
        final User? user = userCredential.user;
        if (user != null) {
          await _updateUserDocument(user, user.displayName ?? "Parent");
        }
        return user;
      } else {
        // Mobile flow
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) return null;

        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        final UserCredential userCredential = await _auth.signInWithCredential(credential);
        final User? user = userCredential.user;

        if (user != null) {
          await _updateUserDocument(user, user.displayName ?? "Parent");
        }
        return user;
      }
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase Auth Error (Google): ${e.code} - ${e.message}");
      rethrow;
    } catch (e) {
      debugPrint("Google Sign In Error: $e");
      rethrow;
    }
  }

  // Sign in Anonymously (for quick Guest Test)
  Future<User?> signInAnonymously() async {
    try {
      final UserCredential result = await _auth.signInAnonymously();
      final User? user = result.user;
      if (user != null) {
        await _updateUserDocument(user, "Guest Parent");
      }
      return user;
    } on FirebaseAuthException catch (e) {
      debugPrint("Firebase Auth Error (Anonymous): ${e.code} - ${e.message}");
      rethrow;
    } catch (e) {
      debugPrint("Anonymous Sign In Error: $e");
      rethrow;
    }
  }

  Future<void> _updateUserDocument(User user, String name) async {
    final docRef = _firestore.collection('users').doc(user.uid);
    final doc = await docRef.get();
    
    if (!doc.exists) {
      await docRef.set({
        'uid': user.uid,
        'parentName': name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      if (!kIsWeb) {
        await _googleSignIn.signOut();
      }
      return await _auth.signOut();
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  // Get current user details from Firestore
  Future<UserModel?> getUserDetails() async {
    User? currentUser = _auth.currentUser;
    if (currentUser != null) {
      try {
        DocumentSnapshot doc = await _firestore.collection('users').doc(currentUser.uid).get();
        if (doc.exists) {
          return UserModel.fromMap(doc.data() as Map<String, dynamic>, currentUser.uid);
        }
      } catch (e) {
        debugPrint("Error fetching user details: $e");
      }
    }
    return null;
  }
}
