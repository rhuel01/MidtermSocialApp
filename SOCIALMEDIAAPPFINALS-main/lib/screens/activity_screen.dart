//------------------ IMPORTS ------------------
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/activity_item.dart';
import '../services/database_service.dart';
import 'movie_screen.dart';
import 'user_profile_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ ACTIVITY SCREEN CLASS ------------------
/*
Purpose:
Displays social information. The 'FRIENDS' tab shows a searchable, alphabetical list 
of users the current user follows (contacts style). The 'MY ACTIVITY' tab shows the 
user's own activity feed.

Used In:
MainNavigation (main.dart) as the fourth tab.

Parameters:
None

Returns:
A StatefulWidget that renders the social screen.
*/
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with SingleTickerProviderStateMixin {
  //------------------ STATE VARIABLES ------------------
  // Controller for switching between 'FRIENDS' and 'MY ACTIVITY' tabs
  late TabController _tabController;
  // Controller for the friends search input
  final TextEditingController _friendSearchController = TextEditingController();
  // Stores the current search query for filtering followed users
  String _friendSearchQuery = '';
  // UID of the currently logged-in user
  final String _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  // Service to handle database interactions
  final DatabaseService _dbService = DatabaseService();
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the TabController when the widget is first created.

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
    _tabController = TabController(length: 2, vsync: this);
  }

  /*
  Purpose:
  Disposes of controllers to free up resources.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _tabController.dispose();
    _friendSearchController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Navigates to the profile screen of a specific user.

  Used In:
  Called when a user is tapped in the friends list or activity feed.

  Parameters:
  String? userId - The ID of the user to navigate to.

  Returns:
  void
  */
  void _navigateToUser(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    if (userId == _uid) return;

    final doc = await _dbService.getUserDoc(userId);
    if (doc.exists && mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => UserProfileScreen(userId: userId, userData: doc.data() as Map<String, dynamic>)));
    }
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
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
        // Bottom Tab Bar for filtering activity
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFD81B60),
          indicatorWeight: 3,
          labelColor: const Color(0xFFF28C00),
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, fontSize: 13),
          tabs: const [
            Tab(text: 'FRIENDS'),
            Tab(text: 'MY ACTIVITY'),
          ],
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
        // Renders the feed based on the active tab
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildFriendsList(),
            _buildActivityFeed(),
          ],
        ),
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Builds a contact-style list of users the current user is following.
  Includes a search bar and sorts the list alphabetically by full name.

  Used In:
  The first tab ('FRIENDS') of the TabBarView.

  Parameters:
  None

  Returns:
  A Widget containing the searchable friends list.
  */
  Widget _buildFriendsList() {
    return Column(
      children: [
        // Search Bar (Contacts style)
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: TextField(
              controller: _friendSearchController,
              onChanged: (val) {
                setState(() {
                  _friendSearchQuery = val.toLowerCase();
                });
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search followed users...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFFF28C00)),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ),
        // Stream of users being followed
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(_uid)
                .collection('following')
                .snapshots(),
            builder: (context, followingSnapshot) {
              if (followingSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
              }

              final followingIds = followingSnapshot.data?.docs.map((doc) => doc.id).toList() ?? [];

              if (followingIds.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text('You are not following anyone yet.', 
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38)),
                  ),
                );
              }

              // Fetch details for all followed users for sorting and searching
              return FutureBuilder<List<DocumentSnapshot>>(
                future: Future.wait(followingIds.map((id) => FirebaseFirestore.instance.collection('users').doc(id).get())),
                builder: (context, usersSnapshot) {
                  if (!usersSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
                  }

                  // Convert docs to data and filter by search query
                  final followedUsers = usersSnapshot.data!
                      .where((doc) => doc.exists)
                      .map((doc) => {
                            ...doc.data() as Map<String, dynamic>,
                            'id': doc.id,
                          })
                      .where((user) {
                        final fullName = (user['fullName'] ?? '').toString().toLowerCase();
                        final username = (user['username'] ?? '').toString().toLowerCase();
                        return fullName.contains(_friendSearchQuery) || username.contains(_friendSearchQuery);
                      })
                      .toList();

                  // Sort the list alphabetically by Full Name
                  followedUsers.sort((a, b) {
                    final nameA = (a['fullName'] ?? '').toString().toLowerCase();
                    final nameB = (b['fullName'] ?? '').toString().toLowerCase();
                    return nameA.compareTo(nameB);
                  });

                  if (followedUsers.isEmpty) {
                    return const Center(
                      child: Text('No matching friends found.', 
                        style: TextStyle(color: Colors.white38)),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: followedUsers.length,
                    itemBuilder: (context, index) {
                      final userData = followedUsers[index];
                      final userId = userData['id'];
                      return _buildUserContactTile(userData, userId);
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /*
  Purpose:
  Renders an individual user tile for the contacts list.

  Used In:
  ListView.builder inside _buildFriendsList.

  Parameters:
  Map<String, dynamic> userData - Data of the user to display.
  String userId - Firestore ID of the user.

  Returns:
  A Widget (ListTile) representing the user.
  */
  Widget _buildUserContactTile(Map<String, dynamic> userData, String userId) {
    final profileImg = userData['profileImageUrl'] ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFD81B60).withOpacity(0.2),
          // Handles both URL and Base64 images
          backgroundImage: profileImg != ''
              ? (profileImg.startsWith('http') 
                  ? NetworkImage(profileImg) 
                  : MemoryImage(base64Decode(profileImg))) as ImageProvider
              : null,
          child: profileImg == '' ? const Icon(Icons.person, color: Color(0xFFD81B60)) : null,
        ),
        title: Text(userData['fullName'] ?? 'User', 
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text('@${userData['username']}', 
            style: const TextStyle(color: Color(0xFF40C4FF), fontSize: 13)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
        onTap: () => _navigateToUser(userId),
      ),
    );
  }

  /*
  Purpose:
  Builds the activity feed for the current user.

  Used In:
  The second tab ('MY ACTIVITY') of the TabBarView.

  Parameters:
  None

  Returns:
  A Widget (StreamBuilder) showing the user's activity.
  */
  Widget _buildActivityFeed() {
    // Queries for current user's reviews and social activity
    Query reviewsQuery = FirebaseFirestore.instance.collection('reviews').where('userId', isEqualTo: _uid);
    Query activityQuery = FirebaseFirestore.instance.collection('activity').where('fromUserId', isEqualTo: _uid);

    return StreamBuilder<QuerySnapshot>(
      stream: reviewsQuery.snapshots(),
      builder: (context, reviewsSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: activityQuery.snapshots(),
          builder: (context, socialSnap) {
            if (reviewsSnap.connectionState == ConnectionState.waiting || socialSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
            }

            // Combine results from both streams
            final List<DocumentSnapshot> allDocs = [];
            if (reviewsSnap.hasData) allDocs.addAll(reviewsSnap.data!.docs);
            if (socialSnap.hasData) allDocs.addAll(socialSnap.data!.docs);

            // Sort by timestamp descending
            allDocs.sort((a, b) {
              final t1 = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
              final t2 = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
              if (t1 == null) return 1;
              if (t2 == null) return -1;
              return t2.compareTo(t1);
            });

            if (allDocs.isEmpty) {
              return const Center(child: Text('No activity found.', style: TextStyle(color: Colors.white54)));
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: allDocs.length,
              itemBuilder: (context, index) {
                final doc = allDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                final isReview = doc.reference.parent.id == 'reviews';

                if (isReview) {
                  return GestureDetector(
                    onTap: () async {
                      final movieId = data['movieId'];
                      if (movieId != null) {
                        final movieDoc = await FirebaseFirestore.instance.collection('movies').doc(movieId).get();
                        if (movieDoc.exists && mounted) {
                          final movieData = movieDoc.data() as Map<String, dynamic>;
                          movieData['id'] = movieDoc.id;
                          Navigator.push(context, MaterialPageRoute(builder: (context) => MovieScreen(movieData: movieData)));
                        }
                      }
                    },
                    child: ActivityItem(
                      user: 'You',
                      action: 'reviewed ${data['movieTitle']}',
                      timestamp: data['timestamp'],
                      icon: data['isLiked'] == true ? Icons.favorite : Icons.rate_review,
                      iconColor: data['isLiked'] == true ? const Color(0xFFD81B60) : const Color(0xFFF28C00),
                      profileImg: data['userProfileImg'],
                      onProfileTap: () => _navigateToUser(data['userId']),
                    ),
                  );
                } else {
                  String toName = data['toUsername'] ?? 'someone';
                  return GestureDetector(
                    onTap: () => _navigateToUser(data['toUserId']),
                    child: ActivityItem(
                      user: 'You',
                      action: 'followed $toName',
                      timestamp: data['timestamp'],
                      icon: Icons.person_add,
                      iconColor: const Color(0xFF40C4FF),
                      onProfileTap: () => _navigateToUser(data['fromUserId']),
                    ),
                  );
                }
              },
            );
          },
        );
      },
    );
  }
  //------------------ END UI WIDGETS ------------------
}
