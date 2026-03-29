//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import '../widgets/review_item.dart';
import 'user_profile_screen.dart';
import 'profile_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ MOVIE ALL REVIEWS SCREEN CLASS ------------------
/*
Purpose:
Displays a full-screen list of all reviews and their replies for a specific movie. 
Allows users to upvote/downvote reviews and post their own replies.

Used In:
movie_screen.dart when the 'See More' button in the reviews section is tapped.

Parameters:
String movieId - The ID of the movie to show reviews for.
String movieTitle - The title of the movie for the AppBar display.

Returns:
A StatefulWidget that renders the detailed reviews list.
*/
class MovieAllReviewsScreen extends StatefulWidget {
  final String movieId;
  final String movieTitle;

  const MovieAllReviewsScreen({super.key, required this.movieId, required this.movieTitle});

  @override
  State<MovieAllReviewsScreen> createState() => _MovieAllReviewsScreenState();
}

class _MovieAllReviewsScreenState extends State<MovieAllReviewsScreen> {
  //------------------ STATE VARIABLES ------------------
  // UID of the currently logged-in user
  final String _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  // Controller for the reply text input field
  final TextEditingController _replyController = TextEditingController();
  // Stores the ID of the review currently being replied to
  String? _activeReplyId;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Disposes of the reply controller when the screen is closed.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Handles upvoting and downvoting logic for both reviews and replies. 
  Updates Firestore documents with user IDs to prevent double-voting.

  Used In:
  Called from the up/down arrow buttons in the UI.

  Parameters:
  String collectionPath - The path to the Firestore collection.
  String docId - The document ID of the review/reply.
  Map<String, dynamic> data - The current data of the document.
  bool isUpvote - True for upvote, false for downvote.

  Returns:
  Future<void>
  */
  Future<void> _handleVote(String collectionPath, String docId, Map<String, dynamic> data, bool isUpvote) async {
    final List upvotedBy = data['upvotedByUsers'] ?? [];
    final List downvotedBy = data['downvotedByUsers'] ?? [];
    
    final bool alreadyUpvoted = upvotedBy.contains(_currentUid);
    final bool alreadyDownvoted = downvotedBy.contains(_currentUid);

    final docRef = FirebaseFirestore.instance.doc('$collectionPath/$docId');

    if (isUpvote) {
      if (alreadyUpvoted) {
        // Toggle off upvote
        await docRef.update({'likeCount': FieldValue.increment(-1), 'upvotedByUsers': FieldValue.arrayRemove([_currentUid])});
      } else {
        // Add upvote and remove downvote if active
        await docRef.update({
          'likeCount': FieldValue.increment(alreadyDownvoted ? 2 : 1),
          'upvotedByUsers': FieldValue.arrayUnion([_currentUid]),
          'downvotedByUsers': FieldValue.arrayRemove([_currentUid]),
        });
      }
    } else {
      if (alreadyDownvoted) {
        // Toggle off downvote
        await docRef.update({'likeCount': FieldValue.increment(1), 'downvotedByUsers': FieldValue.arrayRemove([_currentUid])});
      } else {
        // Add downvote and remove upvote if active
        await docRef.update({
          'likeCount': FieldValue.increment(alreadyUpvoted ? -2 : -1),
          'downvotedByUsers': FieldValue.arrayUnion([_currentUid]),
          'upvotedByUsers': FieldValue.arrayRemove([_currentUid]),
        });
      }
    }
  }

  /*
  Purpose:
  Saves a new reply to a specific review in Firestore.

  Used In:
  Called when the 'send' icon is pressed in the reply input field.

  Parameters:
  String reviewId - The ID of the review being replied to.
  String? media - The Base64 string of the attached image.

  Returns:
  Future<void>
  */
  Future<void> _postReply(String reviewId, String? media) async {
    if (_replyController.text.trim().isEmpty && media == null) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      // Fetch user profile info to include in the reply document
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final username = userDoc.data()?['username'] ?? user.email?.split('@')[0] ?? 'Anonymous';
      final profileImg = userDoc.data()?['profileImageUrl'] ?? '';

      // Create the reply in the sub-collection of the review
      await FirebaseFirestore.instance.collection('reviews').doc(reviewId).collection('replies').add({
        'userId': user.uid,
        'username': username,
        'userProfileImg': profileImg,
        'replyText': _replyController.text.trim(),
        'mediaUrl': media,
        'mediaType': media != null ? 'image' : null,
        'timestamp': FieldValue.serverTimestamp(),
        'likeCount': 0,
        'upvotedByUsers': [],
        'downvotedByUsers': [],
      });

      // Clear input and hide the input field
      _replyController.clear();
      setState(() => _activeReplyId = null);
    } catch (e) {
      debugPrint('Error posting reply: $e');
    }
  }

  /*
  Purpose:
  Navigates to the profile screen of a specific user.

  Used In:
  Called when a username or avatar is tapped.

  Parameters:
  String userId - The target user's ID.

  Returns:
  void
  */
  void _navigateToUser(String userId) async {
    if (userId == _currentUid) {
      // Navigate to current user's profile
      Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
      return;
    }
    // Navigate to another user's profile screen
    final doc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    if (doc.exists && mounted) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => UserProfileScreen(userId: userId, userData: doc.data() as Map<String, dynamic>)));
    }
  }

  void _showFullScreenImage(String base64String) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: const CloseButton(color: Colors.white)),
          body: Center(
            child: InteractiveViewer(
              child: Image.memory(base64Decode(base64String)),
            ),
          ),
        ),
      ),
    );
  }

  /*
  Purpose:
  Formats a Firestore timestamp into a relative "time ago" string.

  Used In:
  Used to display when a review or reply was posted.

  Parameters:
  Timestamp? timestamp - The timestamp to format.

  Returns:
  String - The formatted relative time.
  */
  String _getTimeAgo(Timestamp? timestamp) {
    if (timestamp == null) return 'just now';
    final date = timestamp.toDate();
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}y';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}mo';
    if (diff.inDays > 0) return '${diff.inDays}d';
    if (diff.inHours > 0) return '${diff.inHours}h';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m';
    return 'now';
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: Text('REVIEWS: ${widget.movieTitle}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      // StreamBuilder listens for all reviews for this movie
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('reviews').where('movieId', isEqualTo: widget.movieId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final List<DocumentSnapshot> reviews = snapshot.data!.docs;
          // Sort reviews by popularity (likeCount) descending
          reviews.sort((a, b) {
            final int c1 = (a.data() as Map<String, dynamic>)['likeCount'] ?? 0;
            final int c2 = (b.data() as Map<String, dynamic>)['likeCount'] ?? 0;
            return c2.compareTo(c1);
          });

          if (reviews.isEmpty) return const Center(child: Text('No reviews yet.', style: TextStyle(color: Colors.grey)));

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final doc = reviews[index];
              final data = doc.data() as Map<String, dynamic>;
              
              return ReviewItem(
                reviewId: doc.id,
                data: data,
                currentUid: _currentUid,
                onVote: (path, id, d, isUp) => _handleVote(path, id, d, isUp),
                onNavigateToUser: _navigateToUser,
                activeReplyId: _activeReplyId,
                onToggleReply: (id) => setState(() => _activeReplyId = (_activeReplyId == id ? null : id)),
                replyController: _replyController,
                onPostReply: (media) => _postReply(doc.id, media),
                repliesList: _buildRepliesList(doc.id),
                getTimeAgo: _getTimeAgo,
              );
            },
          );
        },
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Creates the UI for upvoting and downvoting with a score indicator.

  Used In:
  _buildReviewItem() and inside the replies list.

  Parameters:
  String path - Collection path.
  String id - Document ID.
  Map<String, dynamic> data - Document data.
  int score - Current score.
  bool isUp - If current user upvoted.
  bool isDown - If current user downvoted.

  Returns:
  A Widget containing up/down arrows and score.
  */
  Widget _buildVoteControl(String path, String id, Map<String, dynamic> data, int score, bool isUp, bool isDown) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => _handleVote(path, id, data, true),
          child: Icon(
            Icons.arrow_upward,
            size: 18,
            color: isUp ? const Color(0xFFFF4500) : const Color(0xFF9CA3AF),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            score.toString(),
            style: TextStyle(
              color: isUp ? const Color(0xFFFF4500) : (isDown ? const Color(0xFF7193FF) : Colors.white),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        GestureDetector(
          onTap: () => _handleVote(path, id, data, false),
          child: Icon(
            Icons.arrow_downward,
            size: 18,
            color: isDown ? const Color(0xFF7193FF) : const Color(0xFF9CA3AF),
          ),
        ),
      ],
    );
  }

  /*
  Purpose:
  Fetches and renders all replies for a given review in a nested list format.

  Used In:
  _buildReviewItem() at the bottom of the review column.

  Parameters:
  String reviewId - The ID of the parent review.

  Returns:
  A Widget (StreamBuilder) showing the replies.
  */
  Widget _buildRepliesList(String reviewId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('reviews').doc(reviewId).collection('replies').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
        
        final List<DocumentSnapshot> replies = snapshot.data!.docs;
        // Sort replies by popularity
        replies.sort((a, b) {
          final int c1 = (a.data() as Map<String, dynamic>)['likeCount'] ?? 0;
          final int c2 = (b.data() as Map<String, dynamic>)['likeCount'] ?? 0;
          return c2.compareTo(c1);
        });

        return Container(
          margin: const EdgeInsets.only(top: 16),
          decoration: const BoxDecoration(
            border: Border(left: BorderSide(color: Color(0xFF2A2A2A), width: 1.5)),
          ),
          padding: const EdgeInsets.only(left: 16),
          child: Column(
            children: replies.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final Timestamp? timestamp = data['timestamp'] as Timestamp?;
              final String replierId = data['userId'] ?? '';
              final int score = data['likeCount'] ?? 0;
              final List upvoted = data['upvotedByUsers'] ?? [];
              final List downvoted = data['downvotedByUsers'] ?? [];
              final String? mediaUrl = data['mediaUrl'];

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Replier Avatar
                    GestureDetector(
                      onTap: () => _navigateToUser(replierId),
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: Colors.white10,
                        backgroundImage: data['userProfileImg'] != null && data['userProfileImg'] != '' 
                          ? (data['userProfileImg'].startsWith('http') ? NetworkImage(data['userProfileImg']) : MemoryImage(base64Decode(data['userProfileImg']))) as ImageProvider 
                          : null,
                        child: data['userProfileImg'] == null || data['userProfileImg'] == '' ? const Icon(Icons.person, size: 12, color: Colors.white54) : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, 
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => _navigateToUser(replierId),
                                child: Text(data['username'] ?? 'User', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              ),
                              const SizedBox(width: 6),
                              Text(_getTimeAgo(timestamp), style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(data['replyText'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4)),
                          if (mediaUrl != null && mediaUrl.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: GestureDetector(
                                onTap: () => _showFullScreenImage(mediaUrl),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(base64Decode(mediaUrl), height: 150, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)),
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          // Upvote/Downvote controls for the reply
                          _buildVoteControl('reviews/$reviewId/replies', doc.id, data, score, upvoted.contains(_currentUid), downvoted.contains(_currentUid)),
                        ]
                      )
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END MOVIE ALL REVIEWS SCREEN CLASS ------------------
