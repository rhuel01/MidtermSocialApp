//------------------ IMPORTS ------------------
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
//------------------ END IMPORTS ------------------

//------------------ DATABASE SERVICE CLASS ------------------
/*
Purpose:
Handles all interactions with the Firestore database, including fetching movies, 
managing user roles, handling watchlists, and voting on reviews.
*/
class DatabaseService {
  //------------------ VARIABLES ------------------
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  //------------------ END VARIABLES ------------------

  //------------------ USER RELATED FUNCTIONS ------------------
  Future<bool> isAdmin() async {
    if (_currentUid.isEmpty) return false;
    final doc = await _firestore.collection('users').doc(_currentUid).get();
    final data = doc.data() as Map<String, dynamic>?;
    return data?['role'] == 'admin';
  }

  Future<DocumentSnapshot> getUserDoc(String userId) {
    return _firestore.collection('users').doc(userId).get();
  }
  //------------------ END USER RELATED FUNCTIONS ------------------

  //------------------ MOVIE RELATED FUNCTIONS ------------------
  Stream<DocumentSnapshot> getMovieStream(String movieId) {
    return _firestore.collection('movies').doc(movieId).snapshots();
  }

  /*
  Purpose:
  Increments the 'viewCount' field of a movie document.
  Uses a more robust approach to ensure the field exists.
  */
  Future<void> incrementMovieViewCount(String movieId) async {
    if (movieId.isEmpty) return;
    try {
      // First attempt: simple update
      await _firestore.collection('movies').doc(movieId).update({
        'viewCount': FieldValue.increment(1)
      });
    } catch (e) {
      debugPrint('Update failed, attempting merge set: $e');
      // Second attempt: set with merge (handles missing documents or fields)
      // Note: If this still fails, it's likely a Permissions (Security Rules) issue.
      await _firestore.collection('movies').doc(movieId).set({
        'viewCount': FieldValue.increment(1)
      }, SetOptions(merge: true));
    }
  }
  //------------------ END MOVIE RELATED FUNCTIONS ------------------

  //------------------ WATCHLIST FUNCTIONS ------------------
  Future<bool> isInWatchlist(String movieId) async {
    if (_currentUid.isEmpty) return false;
    final doc = await _firestore
        .collection('users')
        .doc(_currentUid)
        .collection('watchlist')
        .doc(movieId)
        .get();
    return doc.exists;
  }

  Future<void> addToWatchlist(String movieId, Map<String, dynamic> movieData) {
    return _firestore
        .collection('users')
        .doc(_currentUid)
        .collection('watchlist')
        .doc(movieId)
        .set({
      ...movieData,
      'addedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFromWatchlist(String movieId) {
    return _firestore
        .collection('users')
        .doc(_currentUid)
        .collection('watchlist')
        .doc(movieId)
        .delete();
  }
  //------------------ END WATCHLIST FUNCTIONS ------------------

  //------------------ VOTING FUNCTIONS ------------------
  Future<void> handleVote(String collectionPath, String docId, Map<String, dynamic> data, bool isUpvote) async {
    final List upvotedBy = data['upvotedByUsers'] ?? [];
    final List downvotedBy = data['downvotedByUsers'] ?? [];
    final bool alreadyUpvoted = upvotedBy.contains(_currentUid);
    final bool alreadyDownvoted = downvotedBy.contains(_currentUid);
    final docRef = _firestore.doc('$collectionPath/$docId');

    if (isUpvote) {
      if (alreadyUpvoted) {
        await docRef.update({'upCount': FieldValue.increment(-1), 'upvotedByUsers': FieldValue.arrayRemove([_currentUid])});
      } else {
        await docRef.update({
          'upCount': FieldValue.increment(1),
          'upvotedByUsers': FieldValue.arrayUnion([_currentUid]),
          if (alreadyDownvoted) 'downCount': FieldValue.increment(-1),
          'downvotedByUsers': FieldValue.arrayRemove([_currentUid]),
        });
      }
    } else {
      if (alreadyDownvoted) {
        await docRef.update({'downCount': FieldValue.increment(-1), 'downvotedByUsers': FieldValue.arrayRemove([_currentUid])});
      } else {
        await docRef.update({
          'downCount': FieldValue.increment(1),
          'downvotedByUsers': FieldValue.arrayUnion([_currentUid]),
          if (alreadyUpvoted) 'upCount': FieldValue.increment(-1),
          'upvotedByUsers': FieldValue.arrayRemove([_currentUid]),
        });
      }
    }
    final updatedDoc = await docRef.get();
    final updatedData = updatedDoc.data() as Map<String, dynamic>;
    await docRef.update({'likeCount': (updatedData['upCount'] ?? 0) - (updatedData['downCount'] ?? 0)});
  }
  //------------------ END VOTING FUNCTIONS ------------------

  //------------------ REVIEWS & REPLIES FUNCTIONS ------------------
  Future<void> postReply(String reviewId, String replyText) async {
    if (replyText.trim().isEmpty || _currentUid.isEmpty) return;
    final userDoc = await getUserDoc(_currentUid);
    final data = userDoc.data() as Map<String, dynamic>?;
    await _firestore.collection('reviews').doc(reviewId).collection('replies').add({
      'userId': _currentUid,
      'username': data?['username'] ?? 'Anonymous',
      'userProfileImg': data?['profileImageUrl'] ?? '',
      'replyText': replyText.trim(),
      'timestamp': FieldValue.serverTimestamp(),
      'likeCount': 0, 'upCount': 0, 'downCount': 0, 'upvotedByUsers': [], 'downvotedByUsers': [],
    });
  }

  Stream<QuerySnapshot> getReviewsStream(String movieId) {
    return _firestore.collection('reviews').where('movieId', isEqualTo: movieId).snapshots();
  }

  Stream<QuerySnapshot> getRelatedMoviesStream(String genre) {
    return _firestore.collection('movies').where('genre', isEqualTo: genre).limit(10).snapshots();
  }
  //------------------ END REVIEWS & REPLIES FUNCTIONS ------------------
}
