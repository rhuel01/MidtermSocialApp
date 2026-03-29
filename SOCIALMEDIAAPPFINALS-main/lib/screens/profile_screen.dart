//------------------ IMPORTS ------------------
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import 'user_profile_screen.dart';
import 'movie_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ PROFILE SCREEN CLASS ------------------
/*
Purpose:
Displays the current user's profile, including their bio, followers, following, 
watched films, and watchlist. It also allows the user to edit their profile and log out.

Used In:
MainNavigation (main.dart) as the fifth tab.

Parameters:
None

Returns:
A StatefulWidget that renders the user's personal profile page.
*/
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  //------------------ CONTROLLERS & SERVICES ------------------
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _picker = ImagePicker();
  final DatabaseService _dbService = DatabaseService();
  final AuthService _authService = AuthService();

  // Form key and controllers for the 'Edit Profile' dialog
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _usernameController;
  late TextEditingController _emailController;
  late TextEditingController _bioController;
  late TextEditingController _passwordController;
  
  // Controller for switching between 'Profile' and 'Watchlist' tabs
  late TabController _tabController;
  //------------------ END CONTROLLERS & SERVICES ------------------
  
  //------------------ STATE VARIABLES ------------------
  // Indicates if a profile image is currently being uploaded
  bool _isUploading = false;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes controllers and the tab controller.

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
    _tabController = TabController(length: 2, vsync: this);
  }

  /*
  Purpose:
  Disposes of all controllers to free up memory.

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
    _tabController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Ensures that a user document exists in Firestore for the current user. 
  Creates one if it doesn't exist.

  Used In:
  _pickAndSaveImage and _saveProfile to prevent errors if the document is missing.

  Parameters:
  User user - The current Firebase User object.

  Returns:
  Future<void>
  */
  Future<void> _ensureUserDocumentExists(User user) async {
    final doc = await _dbService.getUserDoc(user.uid);
    if (!doc.exists) {
      await _firestore.collection('users').doc(user.uid).set({
        'fullName': user.email?.split('@')[0] ?? 'User',
        'username': user.email?.split('@')[0].toLowerCase() ?? 'username',
        'email': user.email,
        'bio': '',
        'profileImageUrl': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  /*
  Purpose:
  Opens the image picker gallery, encodes the selected image to Base64, 
  and saves it to the user's Firestore document.

  Used In:
  Called when the user's profile avatar or the camera icon is tapped.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _pickAndSaveImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery, 
      imageQuality: 30,
      maxWidth: 400,
    );
    
    if (image == null) return;
    setState(() => _isUploading = true);

    try {
      final user = _auth.currentUser;
      if (user == null) return;
      
      await _ensureUserDocumentExists(user);
      
      final bytes = await image.readAsBytes();
      String base64Image = base64Encode(bytes);

      await _firestore.collection('users').doc(user.uid).update({'profileImageUrl': base64Image});
    } catch (e) {
      debugPrint('Error uploading image: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  /*
  Purpose:
  Saves changes made in the 'Edit Profile' dialog to Firestore and Firebase Auth.

  Used In:
  Called when 'SAVE CHANGES' is pressed in the edit dialog.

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
      await _ensureUserDocumentExists(user);

      // Updates basic profile info in Firestore
      await _firestore.collection('users').doc(user.uid).update({
        'fullName': _nameController.text.trim(),
        'username': _usernameController.text.trim().toLowerCase(),
        'bio': _bioController.text.trim(),
      });

      // Updates email if it has changed
      if (_emailController.text.trim() != user.email) {
        await user.verifyBeforeUpdateEmail(_emailController.text.trim());
      }

      // Updates password if a new one was provided
      if (_passwordController.text.trim().isNotEmpty) {
        await user.updatePassword(_passwordController.text.trim());
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile Updated')));
      }
    } catch (e) {
      debugPrint('Error saving profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.redAccent)
        );
      }
    }
  }

  /*
  Purpose:
  Shows a confirmation dialog before logging the user out.

  Used In:
  Called from the options menu when 'Log Out' is selected.

  Parameters:
  None

  Returns:
  void
  */
  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1C222E),
        title: const Text('Log Out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to log out?', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); 
              _authService.signOut();
            },
            child: const Text('LOG OUT', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  /*
  Purpose:
  Shows a bottom sheet menu with options to edit profile or logout.

  Used In:
  Called when the menu icon in the AppBar is pressed.

  Parameters:
  None

  Returns:
  void
  */
  void _showOptionsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C222E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(Icons.edit_outlined, color: Colors.white70),
            title: const Text('Edit Profile', style: TextStyle(color: Colors.white)),
            onTap: () {
              Navigator.pop(context);
              _showEditDialog();
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            title: const Text('Log Out', style: TextStyle(color: Colors.redAccent)),
            onTap: () {
              Navigator.pop(context);
              _showLogoutConfirmation();
            },
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        // Stylized app title (Golden with 3D Red Shadow)
        title: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 26,
              letterSpacing: 2,
              color: Color(0xFFF28C00), // Brand Orange/Golden
              shadows: [
                Shadow(
                  offset: Offset(3, 3),
                  color: Color(0xFF910000), // Deep Red Shadow
                ),
              ],
            ),
            children: [
              TextSpan(text: 'CINETRACK'),
            ],
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _showOptionsMenu,
            icon: const Icon(Icons.menu_rounded, color: Colors.white70, size: 24),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F1113), Color(0xFF08090A)],
          ),
        ),
        // Real-time listener for user data updates
        child: StreamBuilder<DocumentSnapshot>(
          stream: _firestore.collection('users').doc(user?.uid).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
            }
            if (!snapshot.hasData || !snapshot.data!.exists) {
              return const Center(
                child: Text('User profile not found.', style: TextStyle(color: Colors.white54)),
              );
            }

            var userData = snapshot.data!.data() as Map<String, dynamic>;
            
            return Column(
              children: [
                _buildProfileHeader(userData),
                // Tab Bar for Profile stats/actions and Watchlist
                TabBar(
                  controller: _tabController,
                  indicatorColor: const Color(0xFFD81B60),
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white38,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
                  tabs: const [
                    Tab(text: 'Profile'),
                    Tab(text: 'Watchlist'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildProfileTab(userData, user?.uid ?? ''),
                      _buildWatchlistTab(user?.uid ?? ''),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Builds the top section of the profile, including the avatar, name, and bio.

  Used In:
  build() method at the top of the Column.

  Parameters:
  Map<String, dynamic> userData - Data of the current user.

  Returns:
  A Widget containing the profile header UI.
  */
  Widget _buildProfileHeader(Map<String, dynamic> userData) {
    String? profileImageString = userData['profileImageUrl'];
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickAndSaveImage,
            child: Stack(
              children: [
                // Branded gradient border for avatar
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFD81B60), Color(0xFFF28C00)],
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 50,
                    backgroundColor: const Color(0xFF08090A),
                    backgroundImage: (profileImageString != null && profileImageString != '')
                        ? MemoryImage(base64Decode(profileImageString)) : null,
                    child: profileImageString == null || profileImageString == '' 
                      ? const Icon(Icons.person, size: 50, color: Colors.white24) : null,
                  ),
                ),
                // Camera Icon overlay
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      color: Color(0xFFD81B60),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                  ),
                ),
                // Loading indicator during upload
                if (_isUploading)
                  const Positioned.fill(
                    child: Center(child: CircularProgressIndicator(color: Colors.white)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            userData['fullName']?.toUpperCase() ?? 'USER',
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 1, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            '@${userData['username'] ?? 'username'}',
            style: const TextStyle(color: Color(0xFF40C4FF), fontWeight: FontWeight.bold),
          ),
          // Bio section (if not empty)
          if (userData['bio'] != null && userData['bio'] != '') ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                userData['bio'],
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withOpacity(0.6), height: 1.4),
              ),
            ),
          ]
        ],
      ),
    );
  }

  /*
  Purpose:
  Builds the 'Profile' tab content, containing links to watched films, reviews, etc.

  Used In:
  TabBarView in the build() method.

  Parameters:
  Map<String, dynamic> userData - Data of the current user.
  String uid - The ID of the current user.

  Returns:
  A ListView of profile action items.
  */
  Widget _buildProfileTab(Map<String, dynamic> userData, String uid) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        _buildProfileItem(Icons.movie_outlined, 'Watched Films', () => _showMovieGrid(uid, 'reviews', 'WATCHED FILMS')),
        _buildProfileItem(Icons.rate_review_outlined, 'Reviews', () => _showReviewList(uid)),
        _buildProfileItem(Icons.favorite_border_rounded, 'Likes', () => _showMovieGrid(uid, 'reviews', 'LIKED FILMS', onlyLiked: true)),
        
        // Dynamic counts for Following and Followers
        StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('users').doc(uid).collection('following').snapshots(),
          builder: (context, snapshot) {
            final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
            return _buildProfileItem(Icons.person_add_outlined, 'Following ($count)', () => _showUserList(uid, 'following'));
          }
        ),
        
        StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('users').doc(uid).collection('followers').snapshots(),
          builder: (context, snapshot) {
            final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
            return _buildProfileItem(Icons.people_outline_rounded, 'Followers ($count)', () => _showUserList(uid, 'followers'));
          }
        ),
      ],
    );
  }

  /*
  Purpose:
  Creates a standard list item for the profile tab.

  Used In:
  _buildProfileTab().

  Parameters:
  IconData icon - Leading icon.
  String title - Item text.
  VoidCallback onTap - Action to perform on tap.

  Returns:
  A Widget (Column) with a ListTile and Divider.
  */
  Widget _buildProfileItem(IconData icon, String title, VoidCallback onTap) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: const Color(0xFFF28C00).withOpacity(0.7), size: 22),
          title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 15)),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white24),
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
        ),
        const Divider(height: 1, color: Colors.white10, indent: 64),
      ],
    );
  }

  /*
  Purpose:
  Navigates to a sub-screen displaying a grid of movies (watched or liked).

  Used In:
  _buildProfileTab() action items.

  Parameters:
  String uid - The user ID.
  String collection - Firestore collection to query.
  String title - Screen title.
  bool onlyLiked - Whether to filter only for liked movies.

  Returns:
  void
  */
  void _showMovieGrid(String uid, String collection, String title, {bool onlyLiked = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: const Color(0xFF0F1113),
          appBar: AppBar(
            backgroundColor: Colors.transparent, 
            title: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5)), 
            centerTitle: true
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: onlyLiked 
              ? _firestore.collection('reviews').where('userId', isEqualTo: uid).where('isLiked', isEqualTo: true).snapshots()
              : _firestore.collection('reviews').where('userId', isEqualTo: uid).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
              final docs = snapshot.data!.docs;
              if (docs.isEmpty) return const Center(child: Text('No movies found.', style: TextStyle(color: Colors.grey)));

              return GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.67, crossAxisSpacing: 8, mainAxisSpacing: 8),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final movieId = data['movieId'];

                  return GestureDetector(
                    onTap: () async {
                      if (movieId != null) {
                        final movieDoc = await _firestore.collection('movies').doc(movieId).get();
                        if (movieDoc.exists && mounted) {
                          final movieData = movieDoc.data() as Map<String, dynamic>;
                          movieData['id'] = movieDoc.id;
                          Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: movieData)));
                        } else {
                           Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: data)));
                        }
                      }
                    },
                    child: Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(4), image: DecorationImage(image: NetworkImage(data['movieImg'] ?? ''), fit: BoxFit.cover)),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  /*
  Purpose:
  Navigates to a sub-screen displaying a list of user's reviews.

  Used In:
  _buildProfileTab() 'Reviews' item.

  Parameters:
  String uid - The user ID.

  Returns:
  void
  */
  void _showReviewList(String uid) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: const Color(0xFF0F1113),
          appBar: AppBar(backgroundColor: Colors.transparent, title: const Text('YOUR REVIEWS', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5)), centerTitle: true),
          body: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('reviews').where('userId', isEqualTo: uid).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
              final reviews = List.from(snapshot.data!.docs);
              if (reviews.isEmpty) return const Center(child: Text('No reviews yet.', style: TextStyle(color: Colors.grey)));

              // Sort by timestamp
              reviews.sort((a, b) {
                final t1 = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                final t2 = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                if (t1 == null) return 1;
                if (t2 == null) return -1;
                return t2.compareTo(t1);
              });

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: reviews.length,
                itemBuilder: (context, index) {
                  final data = reviews[index].data() as Map<String, dynamic>;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Image.network(data['movieImg'] ?? '', width: 40, height: 60, fit: BoxFit.cover),
                            const SizedBox(width: 12),
                            Expanded(child: Text(data['movieTitle'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                            Row(children: List.generate(5, (i) => Icon(Icons.star, size: 12, color: i < (data['rating'] ?? 0) ? const Color(0xFFF28C00) : Colors.white10))),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(data['reviewText'] ?? '', style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  /*
  Purpose:
  Navigates to a sub-screen displaying a list of followers or following.

  Used In:
  _buildProfileTab() action items.

  Parameters:
  String uid - The user ID.
  String subCollection - Either 'followers' or 'following'.

  Returns:
  void
  */
  void _showUserList(String uid, String subCollection) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: const Color(0xFF0F1113),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            title: Text(subCollection.toUpperCase(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
            centerTitle: true,
          ),
          body: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('users').doc(uid).collection(subCollection).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
              if (snapshot.data!.docs.isEmpty) return const Center(child: Text('No users yet.', style: TextStyle(color: Colors.grey)));

              return ListView.builder(
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final otherUserId = snapshot.data!.docs[index].id;
                  return FutureBuilder<DocumentSnapshot>(
                    future: _dbService.getUserDoc(otherUserId),
                    builder: (context, userSnap) {
                      if (!userSnap.hasData) return const SizedBox.shrink();
                      final otherUserData = userSnap.data!.data() as Map<String, dynamic>;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: (otherUserData['profileImageUrl'] != null && otherUserData['profileImageUrl'] != '')
                              ? MemoryImage(base64Decode(otherUserData['profileImageUrl'])) : null,
                          child: otherUserData['profileImageUrl'] == null || otherUserData['profileImageUrl'] == ''
                              ? const Icon(Icons.person) : null,
                        ),
                        title: Text(otherUserData['fullName'] ?? 'User', style: const TextStyle(color: Colors.white)),
                        subtitle: Text('@${otherUserData['username']}', style: const TextStyle(color: Color(0xFF40C4FF))),
                        onTap: () {
                          // Navigates to user_profile_screen.dart
                          Navigator.push(context, MaterialPageRoute(builder: (context) => UserProfileScreen(userId: otherUserId, userData: otherUserData)));
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  /*
  Purpose:
  Builds the 'Watchlist' tab content, displaying a grid of movies the user intends to watch.

  Used In:
  TabBarView in the build() method.

  Parameters:
  String uid - The user ID.

  Returns:
  A Widget (StreamBuilder) showing the watchlist grid.
  */
  Widget _buildWatchlistTab(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('users').doc(uid).collection('watchlist').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text('Your watchlist is empty.', style: TextStyle(color: Colors.grey)));

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.67, crossAxisSpacing: 12, mainAxisSpacing: 12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final movieId = data['id'] ?? data['movieId'];

            return GestureDetector(
              onTap: () async {
                if (movieId != null) {
                  // Fetch full movie data and navigate to movie_screen.dart
                  final movieDoc = await _firestore.collection('movies').doc(movieId).get();
                  if (movieDoc.exists && mounted) {
                    final movieData = movieDoc.data() as Map<String, dynamic>;
                    movieData['id'] = movieDoc.id;
                    Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: movieData)));
                  } else {
                     Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: data)));
                  }
                }
              },
              child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: Colors.white.withOpacity(0.05), image: DecorationImage(image: NetworkImage(data['img'] ?? ''), fit: BoxFit.cover)),
              ),
            );
          },
        );
      },
    );
  }

  /*
  Purpose:
  Opens a bottom sheet containing a form to update user details.

  Used In:
  Called from the options menu when 'Edit Profile' is selected.

  Parameters:
  None

  Returns:
  void
  */
  void _showEditDialog() {
    final user = _auth.currentUser;
    if (user != null) {
      // Prefill fields with current data
      _dbService.getUserDoc(user.uid).then((doc) {
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          _nameController.text = data['fullName'] ?? '';
          _usernameController.text = data['username'] ?? '';
          _emailController.text = data['email'] ?? user.email ?? '';
          _bioController.text = data['bio'] ?? '';
        }
      });
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF08090A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('EDIT PROFILE', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.white, letterSpacing: 1)),
                const SizedBox(height: 24),
                _buildTextField(_nameController, 'Full Name', Icons.person_outline),
                _buildTextField(_usernameController, 'Username', Icons.alternate_email_rounded),
                _buildTextField(_emailController, 'Email', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                _buildTextField(_bioController, 'Bio', Icons.info_outline_rounded, maxLines: 3, maxLength: 160),
                _buildTextField(_passwordController, 'Change Password', Icons.lock_outline, isPassword: true),
                const SizedBox(height: 24),
                // Branded save button
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(colors: [Color(0xFFD81B60), Color(0xFFF28C00)]),
                  ),
                  child: ElevatedButton(
                    onPressed: _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size(double.infinity, 55),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('SAVE CHANGES', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /*
  Purpose:
  Creates a styled TextField for the 'Edit Profile' form.

  Used In:
  _showEditDialog().

  Parameters:
  TextEditingController controller - Field controller.
  String label - Placeholder label.
  IconData icon - Prefix icon.
  int maxLines - Max input lines.
  int? maxLength - Character limit.
  bool isPassword - Whether to obscure text.
  TextInputType keyboardType - Type of keyboard to show.

  Returns:
  A Widget containing the styled TextFormField.
  */
  Widget _buildTextField(TextEditingController controller, String label, IconData icon, 
      {int maxLines = 1, int? maxLength, bool isPassword = false, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        obscureText: isPassword,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label, 
          labelStyle: const TextStyle(color: Colors.white38),
          prefixIcon: Icon(icon, color: Colors.white38),
          filled: true, 
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          counterStyle: const TextStyle(color: Colors.white24),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFF28C00), width: 1)),
        ),
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END PROFILE SCREEN CLASS ------------------
