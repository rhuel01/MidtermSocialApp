//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/database_service.dart';
import '../widgets/movie_poster.dart';
import 'movie_screen.dart';
import 'admin_add_list_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ MOVIE LIST DETAIL SCREEN CLASS ------------------
/*
Purpose:
Displays the contents of a specific movie list (e.g., "Recommended Lists"). 
Shows a grid of movies that belong to that list.

Used In:
home_screen.dart and all_lists_screen.dart when a list card is tapped.

Parameters:
String listId - The Firestore document ID of the movie list.
String title - The display title of the list.

Returns:
A StatefulWidget that renders the list detail page.
*/
class MovieListDetailScreen extends StatefulWidget {
  final String listId;
  final String title;

  const MovieListDetailScreen({super.key, required this.listId, required this.title});

  @override
  State<MovieListDetailScreen> createState() => _MovieListDetailScreenState();
}

class _MovieListDetailScreenState extends State<MovieListDetailScreen> {
  //------------------ STATE VARIABLES ------------------
  // Tracks if the current user has administrative privileges
  bool _isAdmin = false;
  // Service to handle database-related logic
  final DatabaseService _dbService = DatabaseService();
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state and checks the current user's admin role.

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
    _checkAdminStatus();
  }

  /*
  Purpose:
  Checks if the current logged-in user has admin rights and updates the state.

  Used In:
  Called in initState to determine if the edit FAB should be shown.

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
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    // Listens for real-time updates to the specific movie list document
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('movie_lists').doc(widget.listId).snapshots(),
      builder: (context, snapshot) {
        final listData = snapshot.hasData ? snapshot.data!.data() as Map<String, dynamic>? : null;
        
        return Scaffold(
          backgroundColor: const Color(0xFF0F0F0F),
          appBar: AppBar(
            // Custom branded title style
            title: Text(
              widget.title.toUpperCase(),
              style: const TextStyle(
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
          body: _buildBody(listData),
          // Floating action button for admins to edit the list - Navigates to admin_add_list_screen.dart
          floatingActionButton: (_isAdmin && listData != null) ? FloatingActionButton(
            heroTag: 'edit_list_fab',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AdminAddListScreen(
                    listId: widget.listId,
                    listData: listData,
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
  Builds the main content of the screen, which is a grid of movies.

  Used In:
  Called inside the build method.

  Parameters:
  Map<String, dynamic>? listData - The data of the movie list from Firestore.

  Returns:
  A Widget (StreamBuilder) that fetches and displays movies from the list.
  */
  Widget _buildBody(Map<String, dynamic>? listData) {
    // Shows loading indicator while list data is fetching
    if (listData == null) return const Center(child: CircularProgressIndicator());
    
    // Extracts the array of movie IDs from the list document
    final List<String> movieIds = List<String>.from(listData['movieIds'] ?? []);

    if (movieIds.isEmpty) {
      return const Center(child: Text('No movies in this list.', style: TextStyle(color: Colors.grey)));
    }

    // Fetches the specific movie documents matching the IDs in the list
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('movies')
          .where(FieldPath.documentId, whereIn: movieIds)
          .snapshots(),
      builder: (context, movieSnapshot) {
        if (!movieSnapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final movies = movieSnapshot.data!.docs;

        return GridView.builder(
          padding: const EdgeInsets.all(16),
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

            return MoviePoster(
              movieId: movieDoc.id,
              title: movie['title'] ?? 'Unknown',
              rating: movie['rating']?.toString() ?? '0.0',
              imageUrl: movie['img'] ?? '',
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
        );
      },
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END MOVIE LIST DETAIL SCREEN CLASS ------------------
