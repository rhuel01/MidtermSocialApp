//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/movie_poster.dart';
import 'movie_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ POPULAR MOVIES SCREEN CLASS ------------------
/*
Purpose:
Displays a grid of movies that are currently popular, determined by the 
number of reviews they have received in the last 7 days.

Used In:
Navigated to from the 'POPULAR THIS WEEK' header in home_screen.dart.

Parameters:
None

Returns:
A StatefulWidget that renders the popular movies grid.
*/
class PopularMoviesScreen extends StatefulWidget {
  const PopularMoviesScreen({super.key});

  @override
  State<PopularMoviesScreen> createState() => _PopularMoviesScreenState();
}

class _PopularMoviesScreenState extends State<PopularMoviesScreen> {
  //------------------ STATE VARIABLES ------------------
  // Indicates if the movies are currently being fetched from Firestore
  bool _isLoading = true;
  // List of movie data maps to display in the grid
  List<Map<String, dynamic>> _popularMovies = [];
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state and triggers the fetching of popular movies.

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
    _fetchPopularMovies();
  }

  /*
  Purpose:
  Calculates popularity by counting recent reviews and fetches movie details 
  for the top 20 most-reviewed movies.

  Used In:
  Called in initState.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _fetchPopularMovies() async {
    setState(() => _isLoading = true);

    try {
      // 1. Get all reviews from the last 7 days
      final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
      final reviewsSnapshot = await FirebaseFirestore.instance
          .collection('reviews')
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(sevenDaysAgo))
          .get();

      // 2. Count reviews per movieId
      Map<String, int> movieReviewCounts = {};
      for (var doc in reviewsSnapshot.docs) {
        final data = doc.data();
        final movieId = data['movieId'] as String?;
        if (movieId != null) {
          movieReviewCounts[movieId] = (movieReviewCounts[movieId] ?? 0) + 1;
        }
      }

      // 3. Sort movieIds by count descending (most reviewed first)
      var sortedMovieIds = movieReviewCounts.keys.toList()
        ..sort((a, b) => movieReviewCounts[b]!.compareTo(movieReviewCounts[a]!));

      // 4. Fetch movie details for these IDs
      List<Map<String, dynamic>> moviesList = [];
      
      // If no recent reviews exist, fallback to showing a selection of movies
      if (sortedMovieIds.isEmpty) {
        final allMovies = await FirebaseFirestore.instance.collection('movies').limit(20).get();
        for (var doc in allMovies.docs) {
          final data = doc.data();
          data['id'] = doc.id;
          data['reviewCount'] = 0;
          moviesList.add(data);
        }
      } else {
        // Fetch specific movie documents for the top sorted IDs
        for (var id in sortedMovieIds.take(20)) {
          final movieDoc = await FirebaseFirestore.instance.collection('movies').doc(id).get();
          if (movieDoc.exists) {
            final data = movieDoc.data()!;
            data['id'] = movieDoc.id;
            data['reviewCount'] = movieReviewCounts[id];
            moviesList.add(data);
          }
        }
      }

      // Update the state with the results
      if (mounted) {
        setState(() {
          _popularMovies = moviesList;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching popular movies: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        // Custom branded title style
        title: const Text(
          'POPULAR THIS WEEK',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            letterSpacing: 1,
            color: Color(0xFFF28C00), // Brand Golden/Orange
            shadows: [
              Shadow(
                offset: Offset(2, 2),
                color: Color(0xFF910000), // Deep Red Shadow
              ),
            ],
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      // Displays loading indicator, empty message, or the movies grid
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)))
          : _popularMovies.isEmpty
              ? const Center(child: Text('No popular movies found.', style: TextStyle(color: Colors.grey)))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _popularMovies.length,
                  itemBuilder: (context, index) {
                    final movie = _popularMovies[index];
                    return MoviePoster(
                      movieId: movie['id'],
                      title: movie['title'] ?? 'Unknown',
                      rating: movie['rating']?.toString() ?? '0.0',
                      imageUrl: movie['img'] ?? '',
                      showReviewCount: true,
                      onTap: () {
                        // Navigates to movie_screen.dart when a movie is tapped
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MovieScreen(movieData: movie),
                          ),
                        );
                      },
                    );
                  },
                ),
    );
  }
}
//------------------ END POPULAR MOVIES SCREEN CLASS ------------------
