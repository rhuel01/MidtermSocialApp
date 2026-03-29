//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
//------------------ END IMPORTS ------------------

//------------------ LOGIN SCREEN CLASS ------------------
/*
Purpose:
Provides the interface for user authentication (Login and Registration).

Used In:
Set as the starting screen in main.dart if no user is authenticated.

Parameters:
None

Returns:
A StatefulWidget that renders the Login or Signup form.
*/
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  //------------------ CONTROLLERS ------------------
  // Key to identify and validate the form
  final _formKey = GlobalKey<FormState>();
  // Controller for the email input field
  final _emailController = TextEditingController();
  // Controller for the password input field
  final _passwordController = TextEditingController();
  // Service to handle Firebase authentication logic
  final AuthService _authService = AuthService();
  //------------------ END CONTROLLERS ------------------
  
  //------------------ STATE VARIABLES ------------------
  // Toggles between Login mode and Signup mode
  bool _isLogin = true;
  // Indicates if an authentication request is in progress
  bool _isLoading = false;
  // Toggles password visibility
  bool _obscurePassword = true;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Handles the submission of the login or registration form.

  Used In:
  Called when the 'LOGIN' or 'CREATE ACCOUNT' button is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _submit() async {
    // Validates the form fields before proceeding
    if (!_formKey.currentState!.validate()) return;

    // Shows the loading indicator
    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        // Calls the sign-in service
        await _authService.signIn(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        // Calls the sign-up service
        await _authService.signUp(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      }
    } on FirebaseAuthException catch (e) {
      // Handles specific Firebase authentication errors
      String message = 'An error occurred, please check your credentials.';
      if (e.code == 'user-not-found') {
        message = 'No user found for that email.';
      } else if (e.code == 'wrong-password') {
        message = 'Wrong password provided.';
      } else if (e.code == 'email-already-in-use') {
        message = 'The account already exists for that email.';
      } else if (e.code == 'weak-password') {
        message = 'The password provided is too weak.';
      }

      // Displays the error message to the user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
        );
      }
    } catch (e) {
      // Handles any other unexpected errors
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('An unexpected error occurred.')),
        );
      }
    } finally {
      // Hides the loading indicator
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /*
  Purpose:
  Sends a password reset email to the provided address.

  Used In:
  Called when the 'Forgot Password?' button is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    // Validates the email field before sending the reset request
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email to reset your password.')),
      );
      return;
    }

    try {
      // Calls the password reset service
      await _authService.sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent! Check your inbox.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      // Displays any errors from Firebase
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'An error occurred.'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  void dispose() {
    // Cleans up the controllers when the widget is disposed
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        // Background gradient for the login screen
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A1C1E),
              Color(0xFF08090A),
            ],
          ),
        ),
        child: Stack(
          children: [
            // Decorative background circle
            Positioned(
              top: -100,
              right: -50,
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFD81B60).withOpacity(0.05),
                ),
              ),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // App Logo
                      Image.asset(
                        'assets/images/cinetrack_logo.png',
                        height: 180,
                      ),
                      const SizedBox(height: 40),
                      // Email Input Field
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: 'Email',
                          prefixIcon: const Icon(Icons.email_outlined),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty || !value.contains('@')) {
                            return 'Please enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      // Password Input Field
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_off : Icons.visibility,
                              color: Colors.white.withOpacity(0.5),
                            ),
                            onPressed: () {
                              // Toggles the obscure text state
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        validator: (value) {
                          // Skips password length validation for login
                          if (_isLogin) return null;
                          if (value == null || value.length < 6) {
                            return 'Password must be at least 6 characters long';
                          }
                          return null;
                        },
                      ),
                      // Forgot Password Link (Only shown in Login mode)
                      if (_isLogin)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgotPassword,
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      // Submit Button or Loading Indicator
                      _isLoading
                          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)))
                          : Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFD81B60), Color(0xFFF28C00)],
                                ),
                              ),
                              child: ElevatedButton(
                                onPressed: _submit,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  foregroundColor: Colors.white,
                                  shadowColor: Colors.transparent,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                child: Text(
                                  _isLogin ? 'LOGIN' : 'CREATE ACCOUNT',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                              ),
                            ),
                      const SizedBox(height: 16),
                      // Toggle Button between Login and Signup
                      TextButton(
                        onPressed: () => setState(() => _isLogin = !_isLogin),
                        child: Text(
                          _isLogin ? 'Don\'t have an account? Register' : 'Already have an account? Login',
                          style: const TextStyle(color: Color(0xFF40C4FF)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
//------------------ END LOGIN SCREEN CLASS ------------------
