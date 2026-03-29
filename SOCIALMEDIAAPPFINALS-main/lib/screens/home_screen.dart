//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_service.dart';
import '../widgets/list_card.dart';
import '../widgets/movie_poster.dart';
import '../widgets/review_card.dart';
import 'admin_add_movie_screen.dart';
import 'admin_add_list_screen.dart';
import 'movie_screen.dart';
import 'movie_list_detail_screen.dart';
import 'all_lists_screen.dart';
import 'popular_movies_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ HOME SCREEN CLASS ------------------
/*
Purpose:
The main landing screen for authenticated users, displaying films and reviews.

Used In:
MainNavigation (main.dart) as the first tab.

Parameters:
None

Returns:
A StatefulWidget representing the home dashboard.
*/
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  //------------------ STATE VARIABLES ------------------
  // Controller for the top tab bar (FILMS / REVIEWS)
  late TabController _tabController;
  // Tracks if the current user has administrative privileges
  bool _isAdmin = false;
  // Instance of Firestore for database operations
  final _firestore = FirebaseFirestore.instance;
  // Service to handle database-related logic
  final DatabaseService _dbService = DatabaseService();
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state of the widget, sets up the tab controller, and checks admin role.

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
    // Initialize the TabController with 2 tabs
    _tabController = TabController(length: 2, vsync: this);
    // Check if the current user is an admin
    _checkAdminRole();
  }

  /*
  Purpose:
  Disposes of resources when the widget is removed from the tree.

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
    super.dispose();
  }

  /*
  Purpose:
  Checks if the current logged-in user has admin rights and updates the state.

  Used In:
  Called in initState to determine if admin buttons should be shown.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _checkAdminRole() async {
    final isAdmin = await _dbService.isAdmin();
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
      });
    }
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        // Custom branded title with Golden color and 3D Red Drop Shadow (matching reference image)
        title: RichText(
          text: const TextSpan(
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 26,
              letterSpacing: 2,
              color: Color(0xFFF28C00), // Cinematic Golden/Orange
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
        // Top Tab Bar for switching between Films and Reviews
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFD81B60),
          indicatorWeight: 3,
          labelColor: const Color(0xFFF28C00),
          unselectedLabelColor: Colors.grey,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1, fontSize: 13),
          tabs: const [
            Tab(text: 'FILMS'),
            Tab(text: 'REVIEWS'),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          // Subtle background gradient
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F1113),
              Color(0xFF08090A),
            ],
          ),
        ),
        // Renders the selected tab content
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildFilms(),
            _buildReviewsFeed(),
          ],
        ),
      ),
      // Floating Action Buttons for Admin tasks (Only visible to admins)
      floatingActionButton: _isAdmin
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Button to navigate to admin_add_list_screen.dart
                FloatingActionButton.small(
                  heroTag: 'add_list_btn',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AdminAddListScreen()),
                    );
                  },
                  backgroundColor: const Color(0xFF40C4FF),
                  child: const Icon(Icons.playlist_add, color: Colors.black),
                ),
                const SizedBox(height: 12),
                // Button to navigate to admin_add_movie_screen.dart
                FloatingActionButton(
                  heroTag: 'add_movie_btn',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AdminAddMovieScreen()),
                    );
                  },
                  backgroundColor: const Color(0xFFF28C00),
                  child: const Icon(Icons.add, color: Colors.black),
                ),
              ],
            )
          : null,
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Builds the 'FILMS' tab content, including recommended lists and popular movies.

  Used In:
  Called inside the TabBarView of the build method.

  Parameters:
  None

  Returns:
  A Widget (ListView) containing film-related sections.
  */
  Widget _buildFilms() {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 20),
      children: [
        // Recommended Lists Header - Navigates to all_lists_screen.dart
        _buildHeader('RECOMMENDED LISTS', onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AllListsScreen()));
        }),
        const SizedBox(height: 15),
        // Horizontal list of recommended movie lists from Firestore
        SizedBox(
          height: 200,
          child: StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('movie_lists').orderBy('createdAt', descending: true).limit(5).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildPlaceholderCard('No lists yet'),
                  ],
                );
              }

              final lists = snapshot.data!.docs;
              return ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: lists.length,
                itemBuilder: (context, index) {
                  final listDoc = lists[index];
                  final listData = listDoc.data() as Map<String, dynamic>;
                  // Renders a card for each list - Uses list_card.dart
                  return ListCard(
                    title: listData['title'] ?? 'Untitled List',
                    colors: const [Color(0xFFF28C00), Color(0xFFD81B60)],
                    imageUrl: listData['imageUrl'] ?? '',
                    author: listData['createdBy'] ?? 'CineTrack',
                    onTap: () {
                      // Navigates to movie_list_detail_screen.dart
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => MovieListDetailScreen(
                            listId: listDoc.id,
                            title: listData['title'] ?? 'List',
                          ),
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 30),
        // Popular Movies Header - Navigates to popular_movies_screen.dart
        _buildHeader('POPULAR THIS WEEK', onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PopularMoviesScreen()),
          );
        }),
        const SizedBox(height: 15),
        // Grid of popular movies from Firestore
        StreamBuilder<QuerySnapshot>(
          stream: _firestore.collection('movies').orderBy('createdAt', descending: true).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(40.0),
                child: Center(child: Text('No movies available.', style: TextStyle(color: Colors.grey))),
              );
            }

            final List<DocumentSnapshot> movies = snapshot.data!.docs;

            return GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: movies.length,
              itemBuilder: (context, index) {
                final movieDoc = movies[index];
                final movie = movieDoc.data() as Map<String, dynamic>;
                movie['id'] = movieDoc.id;
                
                // Renders a movie poster - Uses movie_poster.dart
                return MoviePoster(
                  movieId: movieDoc.id,
                  title: movie['title'] ?? 'Unknown',
                  rating: movie['rating']?.toString() ?? '0.0',
                  imageUrl: movie['img'] ?? '',
                  onTap: () {
                    // Navigates to movie_screen.dart
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => MovieScreen(movieData: movie),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  //------------------ BUILD REVIEWS FEED ------------------
  /*
  Purpose:
  Builds the 'REVIEWS' tab content, displaying a feed of user reviews.

  Used In:
  Called inside the TabBarView of the build method.

  Parameters:
  None

  Returns:
  A Widget (StreamBuilder) showing a list of reviews.
  */
  Widget _buildReviewsFeed() {
    return StreamBuilder<QuerySnapshot>(
      // Fetches all reviews from Firestore
      stream: _firestore.collection('reviews').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'No reviews yet.',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
          );
        }

        // Logic to group reviews by movie and calculate averages
        Map<String, List<Map<String, dynamic>>> groupedReviews = {};
        for (var doc in snapshot.data!.docs) {
          final data = doc.data() as Map<String, dynamic>;
          final movieId = data['movieId'] as String?;
          if (movieId != null) {
            if (!groupedReviews.containsKey(movieId)) {
              groupedReviews[movieId] = []; //  3 , 1 , 2
                                            //  14  10  50
                                            //  50  14
            }
            groupedReviews[movieId]!.add(data);
          }
        }



        // Sort movies by the number of reviews
        var sortedMovieIds = groupedReviews.keys.toList()
          ..sort((a, b) => groupedReviews[b]!.length.compareTo(groupedReviews[a]!.length));

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: sortedMovieIds.length,
          itemBuilder: (context, index) {
            final movieId = sortedMovieIds[index];
            final reviewsForMovie = groupedReviews[movieId]!;
            final firstReview = reviewsForMovie.first;
            
            // Calculate average rating for the movie based on reviews
            double avgRating = 0;
            for (var review in reviewsForMovie) {
              avgRating += (review['rating'] ?? 0).toDouble();
            }
            avgRating = avgRating / reviewsForMovie.length;

            // Find the most liked comment to display as the 'top comment'
            Map<String, dynamic> topCommentDoc = reviewsForMovie.first;
            int maxLikes = -1;
            for (var review in reviewsForMovie) {
              int likes = review['likeCount'] ?? 0;
              if (likes > maxLikes) {
                maxLikes = likes;
                topCommentDoc = review;
              }
            }

            // Renders a summarized review card - Uses review_card.dart
            return ReviewCard(
              title: firstReview['movieTitle'] ?? 'Unknown Movie',
              img: firstReview['movieImg'] ?? '',
              director: firstReview['director'] ?? 'Unknown Director',
              year: firstReview['year'] ?? '',
              rating: avgRating,
              reviewCount: reviewsForMovie.length,
              topComment: topCommentDoc['reviewText'] ?? 'No comments available.',
              onTap: () async {
                // Fetch full movie data and navigate to movie_screen.dart
                final movieDoc = await _firestore.collection('movies').doc(movieId).get();
                if (movieDoc.exists && mounted) {
                  final movieData = movieDoc.data() as Map<String, dynamic>;
                  movieData['id'] = movieDoc.id;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieScreen(movieData: movieData),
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

  /*
  Purpose:
  Creates a stylized section header with an optional tap action.

  Used In:
  _buildFilms() to separate Recommended Lists and Popular Movies sections.

  Parameters:
  String title - The text to display in the header.
  VoidCallback? onTap - Optional function to call when the header is tapped.

  Returns:
  A Padding widget containing the header UI.
  */
  Widget _buildHeader(String title, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: Colors.white.withOpacity(0.5),
                letterSpacing: 1.5,
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.white.withOpacity(0.3), size: 12),
          ],
        ),
      ),
    );
  }

  /*
  Purpose:
  Displays a placeholder card when a list section is empty.

  Used In:
  _buildFilms() when no recommended lists are found.

  Parameters:
  String title - The message to display in the placeholder.

  Returns:
  A Container widget with a placeholder UI.
  */
  Widget _buildPlaceholderCard(String title) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withOpacity(0.05),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, color: Colors.white.withOpacity(0.2), size: 40),
            const SizedBox(height: 10),
            Text(title, style: TextStyle(color: Colors.white.withOpacity(0.5))),
          ],
        ),
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END HOME SCREEN CLASS ------------------
