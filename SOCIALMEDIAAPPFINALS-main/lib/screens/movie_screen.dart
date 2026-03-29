//------------------ IMPORTS ------------------
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../widgets/review_item.dart';
import '../widgets/movie_poster.dart';
import 'add_reviews_screen.dart';
import 'user_profile_screen.dart';
import 'profile_screen.dart';
import 'movie_all_reviews_screen.dart';
import 'admin_add_movie_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ MOVIE SCREEN CLASS ------------------
/*
Purpose:
Displays detailed information about a specific movie, including its trailer,
description, reviews, and related movies.

Used In:
home_screen.dart, search_screen.dart, and popular_movies_screen.dart
when a movie poster is tapped.

Parameters:
Map<String, dynamic> movieData - A map containing the movie's details (title, image, etc.).

Returns:
A StatefulWidget that renders the movie details page.
*/
class MovieScreen extends StatefulWidget {
  final Map<String, dynamic> movieData;

  const MovieScreen({super.key, required this.movieData});

  @override
  State<MovieScreen> createState() => _MovieScreenState();
}

class _MovieScreenState extends State<MovieScreen> {
  //------------------ CONTROLLERS ------------------
  // Controller for the YouTube video player (trailer)
  YoutubePlayerController? _controller;
  // Controller for the reply text field
  final TextEditingController _replyController = TextEditingController();
  // Service to handle database interactions
  final DatabaseService _dbService = DatabaseService();
  //------------------ END CONTROLLERS ------------------
  
  //------------------ STATE VARIABLES ------------------
  // Tracks if the trailer is currently playing
  bool _isPlaying = false;
  // Stores the ID of the review currently being replied to
  String? _activeReplyId;
  // Stores the UID of the currently logged-in user
  final String _currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  // Tracks if the movie is in the user's watchlist
  bool _isInWatchlist = false;
  // Tracks if the current user has admin permissions
  bool _isAdmin = false;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state, sets up the player, and checks watchlist/admin status.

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
    _setupPlayer();
    _checkWatchlistStatus();
    _checkAdminStatus();
  }

  /*
  Purpose:
  Sets up the YouTube player if a trailer URL is available.

  Used In:
  Called in initState.

  Parameters:
  None

  Returns:
  void
  */
  void _setupPlayer() {
    final String trailerUrl = widget.movieData['trailerUrl'] ?? '';
    if (trailerUrl.isNotEmpty) {
      final String? videoId = YoutubePlayer.convertUrlToId(trailerUrl);
      if (videoId != null) {
        _controller = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(autoPlay: true, mute: false),
        );
      }
    }
  }

  /*
  Purpose:
  Checks if the current user is an admin and updates the UI state.

  Used In:
  Called in initState.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _checkAdminStatus() async {
    final isAdmin = await _dbService.isAdmin();
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
      });
    }
  }

  /*
  Purpose:
  Checks if the current movie is already in the user's watchlist.

  Used In:
  Called in initState.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _checkWatchlistStatus() async {
    final String initialTitle = widget.movieData['title'] ?? 'Unknown';
    final String movieId = widget.movieData['id'] ?? widget.movieData['movieId'] ?? initialTitle.replaceAll(' ', '_').toLowerCase();

    final isInWatchlist = await _dbService.isInWatchlist(movieId);

    if (mounted) {
      setState(() {
        _isInWatchlist = isInWatchlist;
      });
    }
  }

  /*
  Purpose:
  Adds or removes the movie from the user's watchlist.

  Used In:
  Called when the 'WATCHLIST' button is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _toggleWatchlist() async {
    final String initialTitle = widget.movieData['title'] ?? 'Unknown';
    final String movieId = widget.movieData['id'] ?? widget.movieData['movieId'] ?? initialTitle.replaceAll(' ', '_').toLowerCase();

    if (_isInWatchlist) {
      await _dbService.removeFromWatchlist(movieId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Removed from Watchlist')));
      }
    } else {
      await _dbService.addToWatchlist(movieId, widget.movieData);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to Watchlist')));
      }
    }

    setState(() {
      _isInWatchlist = !_isInWatchlist;
    });
  }

  /*
  Purpose:
  Releases controllers when the screen is closed.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _controller?.dispose();
    _replyController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Starts playing the trailer and increments the movie's view count.

  Used In:
  Called when the 'TRAILER' button is pressed.

  Parameters:
  String movieId - The ID of the movie being played.

  Returns:
  void
  */
  void _playInApp(String movieId) async {
    if (_controller != null) {
      setState(() => _isPlaying = true);
      try {
        await _dbService.incrementMovieViewCount(movieId);
      } catch (e) {
        debugPrint('Error incrementing view count: $e');
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No trailer available')));
    }
  }

  /*
  Purpose:
  Calculates a human-readable relative time string (e.g., '5m', '2h').

  Used In:
  Used to display how long ago a review or reply was posted.

  Parameters:
  Timestamp? timestamp - The Firestore timestamp to format.

  Returns:
  String - The formatted time difference.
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

  /*
  Purpose:
  Navigates to the profile screen of a specific user.

  Used In:
  Called when a user's name or avatar is tapped in the reviews section.

  Parameters:
  String userId - The ID of the user to navigate to.

  Returns:
  void
  */
  void _navigateToUser(String userId) async {
    if (userId == _currentUid) {
      Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
      return;
    }
    final doc = await _dbService.getUserDoc(userId);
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
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    final String initialTitle = widget.movieData['title'] ?? 'Unknown';
    // Fallback ID mechanism - potentially problematic if inconsistent
    final String movieId = widget.movieData['id'] ?? widget.movieData['movieId'] ?? initialTitle.replaceAll(' ', '_').toLowerCase();

    // StreamBuilder listens for real-time updates to the movie's data
    return StreamBuilder<DocumentSnapshot>(
      stream: _dbService.getMovieStream(movieId),
      builder: (context, snapshot) {
        final Map<String, dynamic> movieData = snapshot.hasData && snapshot.data!.exists
            ? snapshot.data!.data() as Map<String, dynamic>
            : widget.movieData;
        
        // Extracting data from the document
        final String title = movieData['title'] ?? 'Unknown';
        final String img = movieData['img'] ?? '';
        final String year = movieData['year'] ?? '2024';
        final String director = movieData['director'] ?? 'Unknown';
        final String description = movieData['description'] ?? 'No description available.';
        final String genre = movieData['genre'] ?? 'Drama';
        final int viewCount = movieData['viewCount'] ?? 0;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0F1113), Color(0xFF08090A)],
              ),
            ),
            child: CustomScrollView(
              slivers: [
                // Top header with image or video player
                SliverAppBar(
                  expandedHeight: _isPlaying ? 220 : 300,
                  pinned: true,
                  backgroundColor: const Color(0xFF0F1113),
                  leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white), onPressed: () => Navigator.pop(context)),
                  flexibleSpace: FlexibleSpaceBar(
                    background: _isPlaying && _controller != null
                        ? YoutubePlayer(controller: _controller!)
                        : Image.network(img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: Colors.black)),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Movie Info Row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title, 
                                    style: TextStyle(
                                      color: Colors.white, 
                                      fontSize: 28, 
                                      fontWeight: FontWeight.w900,
                                      shadows: [
                                        Shadow(color: Colors.black.withOpacity(0.5), offset: const Offset(0, 4), blurRadius: 10)
                                      ],
                                    ),
                                  ),
                                  Text('$year • DIRECTED BY $director', style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
                                  const SizedBox(height: 12),
                                  // Genre Chips
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: genre.split(',').map((g) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF28C00).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        g.trim().toUpperCase(), 
                                        style: const TextStyle(color: Color(0xFFF28C00), fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)
                                      ),
                                    )).toList(),
                                  ),
                                  const SizedBox(height: 12),
                                  // View Count
                                  Row(
                                    children: [
                                      const Icon(Icons.play_circle_outline, color: Color(0xFF40C4FF), size: 14),
                                      const SizedBox(width: 4),
                                      Text('$viewCount views', style: const TextStyle(color: Color(0xFF40C4FF), fontSize: 12, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  // Action Buttons (Trailer & Watchlist)
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      // Trailer Button
                                      ElevatedButton.icon(
                                        onPressed: () => _playInApp(movieId),
                                        icon: const Icon(Icons.play_arrow, size: 18),
                                        label: const Text('TRAILER', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white.withOpacity(0.1), 
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 12),
                                          elevation: 4,
                                        ),
                                      ),
                                      // Watchlist Button
                                      Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(20),
                                          gradient: _isInWatchlist ? const LinearGradient(colors: [Color(0xFFD81B60), Color(0xFFF28C00)]) : null,
                                          color: !_isInWatchlist ? Colors.white.withOpacity(0.1) : null,
                                          boxShadow: [
                                            if (_isInWatchlist) BoxShadow(color: const Color(0xFFF28C00).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))
                                          ],
                                        ),
                                        child: ElevatedButton.icon(
                                          onPressed: _toggleWatchlist,
                                          icon: Icon(_isInWatchlist ? Icons.bookmark : Icons.bookmark_border, size: 18),
                                          label: Text(_isInWatchlist ? 'WATCHLISTED' : 'WATCHLIST', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            foregroundColor: Colors.white,
                                            shadowColor: Colors.transparent,
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Smaller movie poster on the right
                            Container(
                              width: 100, 
                              height: 150, 
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8), 
                                image: DecorationImage(image: NetworkImage(img), fit: BoxFit.cover),
                                boxShadow: [
                                  BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5))
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        // Movie Description
                        Text(description, style: const TextStyle(color: Color(0xFF9CA3AF), height: 1.5, fontSize: 14)),
                        const SizedBox(height: 40),
                        // Reviews Section
                        _buildReviewsList(movieId),
                        // Related Movies Section
                        _buildRelatedMovies(movieId, genre),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Admin-only edit button - Navigates to admin_add_movie_screen.dart
          floatingActionButton: _isAdmin ? FloatingActionButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdminAddMovieScreen(
                    movieId: movieId,
                    movieData: movieData,
                  ),
                ),
              );
            },
            backgroundColor: const Color(0xFFF28C00),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.edit_square, color: Colors.black),
          ) : null,
        );
      }
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Builds the list of reviews for the movie, showing the top 3 by default.
  Also calculates and displays a prominent average rating section.

  Used In:
  build() method under the 'REVIEWS' heading.

  Parameters:
  String movieId - The ID of the movie to fetch reviews for.

  Returns:
  A Widget containing the average rating, reviews list, and a 'See More' button.
  */
  Widget _buildReviewsList(String movieId) {
    return StreamBuilder<QuerySnapshot>(
      stream: _dbService.getReviewsStream(movieId),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final List<DocumentSnapshot> reviews = snapshot.data!.docs;

        // Calculate average rating from all reviews
        double totalRating = 0;
        for (var doc in reviews) {
          totalRating += (doc.data() as Map<String, dynamic>)['rating']?.toDouble() ?? 0.0;
        }
        double avgRating = reviews.isEmpty ? 0.0 : totalRating / reviews.length;

        // Sorting reviews by likeCount (score) locally for the preview
        reviews.sort((a, b) {
          final int c1 = (a.data() as Map<String, dynamic>)['likeCount'] ?? 0;
          final int c2 = (b.data() as Map<String, dynamic>)['likeCount'] ?? 0;
          return c2.compareTo(c1);
        });

        final bool hasMore = reviews.length > 3;
        final displayedReviews = reviews.take(3).toList();
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Prominent Average Rating Section
            if (reviews.isNotEmpty) ...[
              const Text('AVERAGE RATING', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.2)),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    avgRating.toStringAsFixed(1),
                    style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: List.generate(5, (index) {
                          double starValue = index + 1;
                          if (avgRating >= starValue) {
                            return const Icon(Icons.star, color: Color(0xFFF28C00), size: 20);
                          } else if (avgRating >= starValue - 0.5) {
                            return const Icon(Icons.star_half, color: Color(0xFFF28C00), size: 20);
                          } else {
                            return const Icon(Icons.star_border, color: Color(0xFFF28C00), size: 20);
                          }
                        }),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Based on ${reviews.length} ${reviews.length == 1 ? 'review' : 'reviews'}',
                        style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
            
            // Heading
            const Text('REVIEWS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.2)),
            const Divider(color: Color(0xFF2A2A2A), height: 32),
            
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayedReviews.length,
              itemBuilder: (context, index) {
                final doc = displayedReviews[index];
                // Individual review item - Uses review_item.dart
                return ReviewItem(
                  reviewId: doc.id,
                  data: doc.data() as Map<String, dynamic>,
                  currentUid: _currentUid,
                  onVote: _dbService.handleVote,
                  onNavigateToUser: _navigateToUser,
                  activeReplyId: _activeReplyId,
                  onToggleReply: (id) => setState(() => _activeReplyId = (_activeReplyId == id ? null : id)),
                  replyController: _replyController,
                  onPostReply: (media) {
                    _postReply(doc.id, _replyController.text, media);
                    _replyController.clear();
                    setState(() => _activeReplyId = null);
                  },
                  repliesList: _buildRepliesList(doc.id),
                  getTimeAgo: _getTimeAgo,
                );
              },
            ),
            // Show 'See More' if there are more than 3 reviews
            if (hasMore)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: TextButton(
                  onPressed: () {
                    // Navigates to movie_all_reviews_screen.dart
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MovieAllReviewsScreen(
                          movieId: movieId,
                          movieTitle: widget.movieData['title'] ?? 'Movie',
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'See More',
                    style: TextStyle(color: Color(0xFFF28C00), fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _postReply(String reviewId, String text, String? media) async {
    if (text.trim().isEmpty && media == null) return;
    final userDoc = await _dbService.getUserDoc(_currentUid);
    final data = userDoc.data() as Map<String, dynamic>?;
    await FirebaseFirestore.instance.collection('reviews').doc(reviewId).collection('replies').add({
      'userId': _currentUid,
      'username': data?['username'] ?? 'Anonymous',
      'userProfileImg': data?['profileImageUrl'] ?? '',
      'replyText': text.trim(),
      'mediaUrl': media,
      'mediaType': media != null ? 'image' : null,
      'timestamp': FieldValue.serverTimestamp(),
      'likeCount': 0, 'upCount': 0, 'downCount': 0, 'upvotedByUsers': [], 'downvotedByUsers': [],
    });
  }

  /*
  Purpose:
  Fetches and displays a horizontal list of movies that share the same genre.

  Used In:
  build() method at the bottom of the screen.

  Parameters:
  String currentMovieId - To exclude the current movie from the list.
  String currentGenre - The genre to match against.

  Returns:
  A Widget containing a row of related movie posters.
  */
  Widget _buildRelatedMovies(String currentMovieId, String currentGenre) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 40),
        const Text('RELATED MOVIES', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.2)),
        const Divider(color: Color(0xFF2A2A2A), height: 32),
        StreamBuilder<QuerySnapshot>(
          stream: _dbService.getRelatedMoviesStream(currentGenre),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
            
            // Filters out the current movie and takes only 3 related movies
            final relatedMovies = snapshot.data!.docs
                .where((doc) => doc.id != currentMovieId)
                .take(3)
                .toList();

            if (relatedMovies.isEmpty) {
              return const Text('No related movies found.', style: TextStyle(color: Colors.grey, fontSize: 12));
            }

            return SizedBox(
              height: 180, // Increased height for bigger posters
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: relatedMovies.length,
                itemBuilder: (context, index) {
                  final movieDoc = relatedMovies[index];
                  final movie = movieDoc.data() as Map<String, dynamic>;
                  movie['id'] = movieDoc.id;
                  
                  return Container(
                    width: 120, // Increased width for bigger posters
                    margin: const EdgeInsets.only(right: 12),
                    child: MoviePoster(
                      movieId: movieDoc.id,
                      title: movie['title'] ?? '',
                      rating: (movie['rating'] ?? 0.0).toString(),
                      imageUrl: movie['img'] ?? '',
                      onTap: () {
                        // Navigates to a new MovieScreen for the related movie
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => MovieScreen(movieData: movie)),
                        );
                      },
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  /*
  Purpose:
  Renders the nested replies for a specific review.

  Used In:
  _buildReviewsList() as a callback for each ReviewItem.

  Parameters:
  String reviewId - The ID of the review to fetch replies for.

  Returns:
  A Widget containing the list of replies.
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
              final int upCount = data['upCount'] ?? 0;
              final int downCount = data['downCount'] ?? 0;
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
                              // Replier Username
                              GestureDetector(
                                onTap: () => _navigateToUser(replierId),
                                child: Text(data['username'] ?? 'User', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              ),
                              const SizedBox(width: 6),
                              // Relative Time
                              Text(_getTimeAgo(timestamp), style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 11)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          // Reply Content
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
                          _buildVoteControl('reviews/$reviewId/replies', doc.id, data, upCount - downCount, upvoted.contains(_currentUid), downvoted.contains(_currentUid)),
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

  /*
  Purpose:
  Creates a voting widget with up/down arrows and a score.

  Used In:
  _buildRepliesList() to handle votes on replies.

  Parameters:
  String path - The Firestore path to the document.
  String id - The document ID.
  Map<String, dynamic> data - The current data of the document.
  int score - The calculated score (up - down).
  bool isUp - Whether the current user upvoted this.
  bool isDown - Whether the current user downvoted this.

  Returns:
  A Widget with voting arrows and a score.
  */
  Widget _buildVoteControl(String path, String id, Map<String, dynamic> data, int score, bool isUp, bool isDown) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Upvote Icon
        GestureDetector(
          onTap: () => _dbService.handleVote(path, id, data, true),
          child: Icon(
            Icons.arrow_upward,
            size: 18,
            color: isUp ? const Color(0xFFD81B60) : const Color(0xFF9CA3AF),
          ),
        ),
        // Score Display
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            score.toString(),
            style: TextStyle(
              color: isUp ? const Color(0xFFD81B60) : (isDown ? const Color(0xFFFF5252) : Colors.white),
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
        // Downvote Icon
        GestureDetector(
          onTap: () => _dbService.handleVote(path, id, data, false),
          child: Icon(
            Icons.arrow_downward,
            size: 18,
            color: isDown ? const Color(0xFFFF5252) : const Color(0xFF9CA3AF),
          ),
        ),
      ],
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END MOVIE SCREEN CLASS ------------------
