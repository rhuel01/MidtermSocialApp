//------------------ IMPORTS ------------------
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//------------------ END IMPORTS ------------------

//------------------ AUTH SERVICE CLASS ------------------
/*
Purpose:
Handles all authentication-related logic, including signing in, 
signing up, password resets, and logging out using Firebase Auth.

Used In:
login_screen.dart, profile_screen.dart, and main.dart.

Parameters:
None

Returns:
An instance of AuthService with methods for user management.
*/
class AuthService {
  //------------------ VARIABLES ------------------
  // Instance of Firebase Authentication
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Instance of Cloud Firestore for storing user profiles
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  //------------------ END VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Signs in a user with their email and password.

  Used In:
  Called in login_screen.dart.

  Parameters:
  String email - User's email address.
  String password - User's password.

  Returns:
  Future<UserCredential> from Firebase Auth.
  */
  Future<UserCredential> signIn(String email, String password) {
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  /*
  Purpose:
  Registers a new user and creates their profile document in Firestore.

  Used In:
  Called in login_screen.dart.

  Parameters:
  String email - User's chosen email.
  String password - User's chosen password.

  Returns:
  Future<UserCredential> of the newly created user.
  */
  Future<UserCredential> signUp(String email, String password) async {
    // Creates the user in Firebase Auth
    UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // If account creation is successful, initialize the user document in Firestore
    if (userCredential.user != null) {
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'fullName': email.split('@')[0],
        'username': email.split('@')[0].toLowerCase(),
        'email': email,
        'bio': 'Hey there! I am using CineTrack.',
        'profileImageUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return userCredential;
  }

  /*
  Purpose:
  Sends a password reset link to the specified email address.

  Used In:
  Called in login_screen.dart.

  Parameters:
  String email - The email to send the reset link to.

  Returns:
  Future<void>
  */
  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email);
  }

  /*
  Purpose:
  Logs the current user out of the application.

  Used In:
  Called in profile_screen.dart.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> signOut() {
    return _auth.signOut();
  }
  //------------------ END FUNCTIONS ------------------
}
//------------------ END AUTH SERVICE CLASS ------------------
