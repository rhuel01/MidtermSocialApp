//------------------ IMPORTS ------------------
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'movie_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ USER PROFILE SCREEN CLASS ------------------
/*
Purpose:
Displays the profile of another user, showing their avatar, bio, liked movies, 
and recent activity. It also allows the current user to follow or unfollow them.

Used In:
home_screen.dart, search_screen.dart, activity_screen.dart, 
and movie_screen.dart when another user's name or avatar is tapped.

Parameters:
String userId - The Firestore ID of the user whose profile is being viewed.
Map<String, dynamic> userData - The basic data of that user.

Returns:
A StatefulWidget that renders the target user's profile.
*/
class UserProfileScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const UserProfileScreen({super.key, required this.userId, required this.userData});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  //------------------ STATE VARIABLES ------------------
  // Tracks if the current user is following the profile being viewed
  bool _isFollowing = false;
  // The UID of the currently logged-in user
  final String _currentUserId = FirebaseAuth.instance.currentUser!.uid;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the screen and checks the follow status from Firestore.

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
    _checkFollowingStatus();
  }

  /*
  Purpose:
  Checks if the current user is already following this specific user in Firestore.

  Used In:
  Called in initState to set the initial button state.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _checkFollowingStatus() async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUserId)
        .collection('following')
        .doc(widget.userId)
        .get();
    
    if (mounted) {
      setState(() {
        _isFollowing = doc.exists;
      });
    }
  }

  /*
  Purpose:
  Handles the follow/unfollow logic, updating both users' collections 
  and logging activity in Firestore.

  Used In:
  Called when the 'FOLLOW' / 'FOLLOWING' button is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _toggleFollow() async {
    // References to the follow relationships in Firestore
    final followingRef = FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUserId)
        .collection('following')
        .doc(widget.userId);

    final followersRef = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .collection('followers')
        .doc(_currentUserId);

    if (_isFollowing) {
      // Unfollow logic: delete the relationship documents
      await followingRef.delete();
      await followersRef.delete();
    } else {
      // Follow logic: create relationship documents and log activity
      final currentUserDoc = await FirebaseFirestore.instance.collection('users').doc(_currentUserId).get();
      final currentUsername = currentUserDoc.data()?['username'] ?? 'User';

      await followingRef.set({'timestamp': FieldValue.serverTimestamp()});
      await followersRef.set({'timestamp': FieldValue.serverTimestamp()});
      
      // Log the social activity for the global feed
      await FirebaseFirestore.instance.collection('activity').add({
        'fromUserId': _currentUserId,
        'fromUsername': currentUsername,
        'toUserId': widget.userId,
        'toUsername': widget.userData['username'] ?? 'Friend',
        'type': 'follow',
        'message': 'started following',
        'timestamp': FieldValue.serverTimestamp(),
      });
    }

    // Toggle the UI state
    if (mounted) {
      setState(() {
        _isFollowing = !_isFollowing;
      });
    }
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    final profileImg = widget.userData['profileImageUrl'] ?? '';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        // Stylized app title
        title: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 22,
              letterSpacing: 1.5,
            ),
            children: [
              TextSpan(text: 'CINE', style: TextStyle(color: Color(0xFFD81B60))),
              TextSpan(text: 'TRACK', style: TextStyle(color: Color(0xFF40C4FF))),
            ],
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F1113), Color(0xFF08090A)],
          ),
        ),
        child: Column(
          children: [
            // User Profile Header Info
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  // Stylized Avatar with gradient border
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFD81B60), Color(0xFFF28C00)],
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 40,
                      backgroundColor: const Color(0xFF08090A),
                      // Handles both URL and Base64 images
                      backgroundImage: profileImg != '' 
                        ? (profileImg.startsWith('http') 
                            ? NetworkImage(profileImg) 
                            : MemoryImage(base64Decode(profileImg))) as ImageProvider
                        : null,
                      child: profileImg == '' ? const Icon(Icons.person, size: 40, color: Colors.white24) : null,
                    ),
                  ),
                  const SizedBox(width: 20),
                  // Name and Follow Button Section
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.userData['fullName'] ?? 'User', 
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text('@${widget.userData['username'] ?? 'username'}',
                          style: const TextStyle(color: Color(0xFF40C4FF), fontWeight: FontWeight.w500, fontSize: 13)),
                        const SizedBox(height: 12),
                        // Follow/Following Button with dynamic branding
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: !_isFollowing ? const LinearGradient(colors: [Color(0xFFD81B60), Color(0xFFF28C00)]) : null,
                            color: _isFollowing ? Colors.white.withOpacity(0.1) : null,
                          ),
                          child: ElevatedButton(
                            onPressed: _toggleFollow,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shadowColor: Colors.transparent,
                              minimumSize: const Size(double.infinity, 38),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(_isFollowing ? 'FOLLOWING' : 'FOLLOW', 
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white10),
            // Tabs for filtering Liked movies and Activity list
            Expanded(
              child: DefaultTabController(
                length: 2,
                child: Column(
                  children: [
                    const TabBar(
                      indicatorColor: Color(0xFFD81B60),
                      indicatorWeight: 3,
                      labelStyle: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
                      unselectedLabelColor: Colors.grey,
                      tabs: [
                        Tab(text: 'LIKES'),
                        Tab(text: 'ACTIVITY'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildLikesGrid(),
                          _buildActivityList(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Builds a grid showing movies the user has liked.

  Used In:
  First tab of the TabBarView.

  Parameters:
  None

  Returns:
  A Widget (StreamBuilder) fetching liked movies from Firestore.
  */
  Widget _buildLikesGrid() {
    return StreamBuilder<QuerySnapshot>(
      // Fetches reviews where isLiked is true for this user
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('userId', isEqualTo: widget.userId)
          .where('isLiked', isEqualTo: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No liked movies yet.', style: TextStyle(color: Colors.grey)));
        }
        final docs = snapshot.data!.docs;

        return GridView.builder(
          padding: const EdgeInsets.all(12),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3, childAspectRatio: 0.67, crossAxisSpacing: 8, mainAxisSpacing: 8),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final movieId = data['movieId'];

            return GestureDetector(
              onTap: () async {
                if (movieId != null) {
                  // Fetches the full movie document and navigates to MovieScreen
                  final movieDoc = await FirebaseFirestore.instance.collection('movies').doc(movieId).get();
                  if (movieDoc.exists && mounted) {
                    final movieData = movieDoc.data() as Map<String, dynamic>;
                    movieData['id'] = movieDoc.id;
                    Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: movieData)));
                  }
                }
              },
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  image: DecorationImage(image: NetworkImage(data['movieImg'] ?? ''), fit: BoxFit.cover),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /*
  Purpose:
  Buildable scrollable list of the user's movie reviews.

  Used In:
  Second tab of the TabBarView.

  Parameters:
  None

  Returns:
  A Widget (StreamBuilder) fetching reviews from Firestore.
  */
  Widget _buildActivityList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('userId', isEqualTo: widget.userId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No recent activity.', style: TextStyle(color: Colors.grey)));
        }
        final docs = List.from(snapshot.data!.docs);

        // Sort reviews by newest first
        docs.sort((a, b) {
          final t1 = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
          final t2 = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
          if (t1 == null) return 1;
          if (t2 == null) return -1;
          return t2.compareTo(t1);
        });

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final review = docs[index].data() as Map<String, dynamic>;
            final movieId = review['movieId'];

            return GestureDetector(
              onTap: () async {
                if (movieId != null) {
                  // Fetches full movie data and navigates to MovieScreen
                  final movieDoc = await FirebaseFirestore.instance.collection('movies').doc(movieId).get();
                  if (movieDoc.exists && mounted) {
                    final movieData = movieDoc.data() as Map<String, dynamic>;
                    movieData['id'] = movieDoc.id;
                    Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: movieData)));
                  }
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    // Movie Poster Preview
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(review['movieImg'] ?? '', width: 40, height: 60, fit: BoxFit.cover)
                    ),
                    const SizedBox(width: 12),
                    // Review Text Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Reviewed ${review['movieTitle']}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(review['reviewText'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END USER PROFILE SCREEN CLASS ------------------
