//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//------------------ END IMPORTS ------------------

//------------------ REVIEWS SCREEN CLASS ------------------
/*
Purpose:
Displays the current user's profile and their movie reviews. 
Allows the user to switch to an edit mode to update their profile information.

Used In:
Previously used as a profile screen; currently similar in functionality to profile_screen.dart.

Parameters:
None

Returns:
A StatefulWidget that renders the profile and reviews interface.
*/
class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  //------------------ CONTROLLERS & SERVICES ------------------
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  // Form key and controllers for the profile edit form
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  late TextEditingController _bioController;
  late TextEditingController _passwordController;
  //------------------ END CONTROLLERS & SERVICES ------------------
  
  //------------------ STATE VARIABLES ------------------
  // Toggles between view mode and edit mode
  bool _isEditing = false;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes all text controllers when the widget is created.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _usernameController = TextEditingController();
    _emailController = TextEditingController();
    _bioController = TextEditingController();
    _passwordController = TextEditingController();
  }

  /*
  Purpose:
  Disposes of all controllers to free up resources.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Logs the user out of the application.

  Used In:
  Called when the logout icon in the AppBar is pressed.

  Parameters:
  BuildContext context - The build context.

  Returns:
  Future<void>
  */
  Future<void> _logout(BuildContext context) async {
    await _auth.signOut();
  }

  /*
  Purpose:
  Validates and saves the edited profile information to Firestore and Firebase Auth.

  Used In:
  Called when the 'SAVE CHANGES' button is pressed in edit mode.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      // Updates user profile details in Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'fullName': _nameController.text.trim(),
        'username': _usernameController.text.trim().toLowerCase(),
        'bio': _bioController.text.trim(),
      });

      // Updates email if changed
      if (_emailController.text.trim() != user.email) {
        await user.verifyBeforeUpdateEmail(_emailController.text.trim());
      }

      // Updates password if provided
      if (_passwordController.text.isNotEmpty) {
        await user.updatePassword(_passwordController.text);
      }

      setState(() => _isEditing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile Updated Successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'EDIT PROFILE' : 'PROFILE',
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5),
        ),
        backgroundColor: Colors.transparent,
        actions: [
          // Show logout button only when not in edit mode
          if (!_isEditing)
            IconButton(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded, color: Color(0xFFFF5252)),
            ),
        ],
      ),
      // StreamBuilder listens for real-time user data updates
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('User profile not found.'));
          }

          var userData = snapshot.data!.data() as Map<String, dynamic>;

          if (!_isEditing) {
            // Sync controllers with current data from Firestore
            _nameController.text = userData['fullName'] ?? '';
            _usernameController.text = userData['username'] ?? '';
            _emailController.text = user?.email ?? '';
            _bioController.text = userData['bio'] ?? '';
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildProfileSection(userData),
              const SizedBox(height: 32),
              // Show review cards only when not in edit mode
              if (!_isEditing) ...[
                const Text(
                  'MY REVIEWS',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1.5),
                ),
                const SizedBox(height: 16),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 3, // Placeholder count
                  itemBuilder: (context, index) => _buildReviewCard(),
                ),
              ]
            ],
          );
        },
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Renders the profile details or the edit form depending on the current state.

  Used In:
  Called inside the ListView of the build method.

  Parameters:
  Map<String, dynamic> userData - Data of the current user.

  Returns:
  A Widget containing the profile or edit UI.
  */
  Widget _buildProfileSection(Map<String, dynamic> userData) {
    return Column(
      children: [
        // Profile Avatar with edit indicator
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            CircleAvatar(
              radius: 60,
              backgroundColor: const Color(0xFFF28C00),
              backgroundImage: userData['profileImageUrl'] != null && userData['profileImageUrl'] != ''
                  ? NetworkImage(userData['profileImageUrl'])
                  : null,
              child: userData['profileImageUrl'] == null || userData['profileImageUrl'] == ''
                  ? const Icon(Icons.person, size: 60, color: Colors.black)
                  : null,
            ),
            if (_isEditing)
              CircleAvatar(
                radius: 18,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: const Icon(Icons.edit, size: 18, color: Colors.black),
              ),
          ],
        ),
        const SizedBox(height: 24),
        // Switch between Profile display and Edit form
        if (!_isEditing)
          Column(
            children: [
              Text(
                userData['fullName'] ?? 'User',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24),
              ),
              Text(
                '@${userData['username'] ?? 'username'}',
                style: const TextStyle(color: Color(0xFFF28C00), fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  userData['bio'] ?? 'No bio yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => setState(() => _isEditing = true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.05),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(160, 45),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30), side: BorderSide(color: Colors.white.withOpacity(0.1))),
                ),
                child: const Text('Edit Profile'),
              ),
            ],
          )
        else
          Form(
            key: _formKey,
            child: Column(
              children: [
                _buildTextField(_nameController, 'Full Name', Icons.person_outline),
                _buildTextField(_usernameController, 'Username', Icons.alternate_email),
                _buildTextField(_emailController, 'Email', Icons.mail_outline, keyboardType: TextInputType.emailAddress),
                _buildTextField(_bioController, 'Bio', Icons.info_outline, maxLines: 3, maxLength: 160),
                _buildTextField(_passwordController, 'Change Password', Icons.lock_outline, isPassword: true),
                const SizedBox(height: 24),
                // Form buttons: Cancel and Save
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _isEditing = false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('CANCEL'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFF28C00),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('SAVE CHANGES', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }

  /*
  Purpose:
  Creates a styled TextField for the profile edit form.

  Used In:
  _buildProfileSection() when in edit mode.

  Parameters:
  TextEditingController controller - Controller for the field.
  String label - Label text.
  IconData icon - Prefix icon.
  bool isPassword - Whether it's a password field.
  TextInputType keyboardType - Keyboard type to display.
  int maxLines - Max number of lines.
  int? maxLength - Character limit.

  Returns:
  A Widget containing the styled TextFormField.
  */
  Widget _buildTextField(TextEditingController controller, String label, IconData icon,
      {bool isPassword = false, TextInputType keyboardType = TextInputType.text, int maxLines = 1, int? maxLength}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        maxLines: maxLines,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        validator: (value) {
          // Required validation for all fields except password
          if (!isPassword && (value == null || value.isEmpty)) {
            return 'Please enter $label';
          }
          return null;
        },
      ),
    );
  }

  /*
  Purpose:
  Builds a placeholder review card UI.

  Used In:
  Called inside the ListView of the build method when not in edit mode.

  Parameters:
  None

  Returns:
  A Container widget representing a movie review.
  */
  Widget _buildReviewCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF14171A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Movie Poster Placeholder
                Container(
                  width: 70,
                  height: 100,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    image: const DecorationImage(
                      image: NetworkImage('https://via.placeholder.com/70x100?text=Poster'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // Movie Details Placeholder
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('POOR THINGS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('2023 • Yorgos Lanthimos', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                      const SizedBox(height: 10),
                      // Rating Stars Placeholder
                      Row(
                        children: List.generate(5, (i) => Icon(Icons.star_rounded, color: i < 4 ? const Color(0xFFF28C00) : Colors.grey, size: 18)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Review footer with activity summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.02),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const CircleAvatar(radius: 12, backgroundColor: Color(0xFF40C4FF)),
                const SizedBox(width: 10),
                const Text('You reviewed this', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                const Spacer(),
                const Icon(Icons.favorite, color: Color(0xFFFF5252), size: 16),
                const SizedBox(width: 4),
                const Text('42', style: TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END REVIEWS SCREEN CLASS ------------------
