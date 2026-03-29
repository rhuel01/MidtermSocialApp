//------------------ IMPORTS ------------------
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/movie_poster.dart';
import 'movie_screen.dart';
import 'user_profile_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ SEARCH SCREEN CLASS ------------------
/*
Purpose:
Allows users to search for both movies and other users within the application.

Used In:
MainNavigation (main.dart) as the second tab.

Parameters:
None

Returns:
A StatefulWidget that renders the search interface with tabs and filters.
*/
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with SingleTickerProviderStateMixin {
  //------------------ CONTROLLERS ------------------
  // Controller for the search input field
  final TextEditingController _searchController = TextEditingController();
  // Controller for switching between MOVIES and USERS tabs
  late TabController _tabController;
  //------------------ END CONTROLLERS ------------------
  
  //------------------ STATE VARIABLES ------------------
  // Stores the current search query entered by the user
  String _searchQuery = '';
  // List of currently selected genre filters
  final List<String> _selectedGenres = [];

  // Predefined list of genres for filtering movies
  final List<String> _genres = [
    'Action', 'Comedy', 'Drama', 'Horror', 'Sci-Fi', 
    'Romance', 'Thriller', 'Animation', 'Documentary'
  ];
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
  Updates the search query state and triggers a rebuild of the UI.

  Used In:
  Called whenever the text in the search TextField changes.

  Parameters:
  String query - The new text entered in the search field.

  Returns:
  void
  */
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  /*
  Purpose:
  Disposes of controllers to prevent memory leaks.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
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
        // Tabs for filtering between movie search and user search
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFD81B60),
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 13),
          unselectedLabelColor: Colors.grey,
          tabs: const [
            Tab(text: 'MOVIES'),
            Tab(text: 'USERS'),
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
        child: Column(
          children: [
            // Search Input Field Container
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search movies or users...',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    prefixIcon: const Icon(Icons.search, color: Color(0xFFF28C00)),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
            ),

            // Displays either the movie grid or user search results based on the active tab
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildMovieGrid(),
                  _buildUserSearch(),
                ],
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
  Builds the movie search interface with genre filters and a grid of results.

  Used In:
  First tab of the TabBarView.

  Parameters:
  None

  Returns:
  A Widget containing genre chips and a StreamBuilder for movies.
  */
  Widget _buildMovieGrid() {
    return Column(
      children: [
        // Horizontal scrollable list of genre filters
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
          child: Row(
            children: [
              // 'All' genre chip to clear filters
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _selectedGenres.isEmpty,
                  onSelected: (bool selected) {
                    setState(() {
                      _selectedGenres.clear();
                    });
                  },
                  selectedColor: const Color(0xFFD81B60).withOpacity(0.2),
                  backgroundColor: Colors.white.withOpacity(0.05),
                  labelStyle: TextStyle(
                    color: _selectedGenres.isEmpty ? const Color(0xFFD81B60) : Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: _selectedGenres.isEmpty ? const Color(0xFFD81B60) : Colors.transparent,
                    ),
                  ),
                ),
              ),
              // Dynamic list of genre chips
              ..._genres.map((genre) {
                final isSelected = _selectedGenres.contains(genre);
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: FilterChip(
                    label: Text(genre),
                    selected: isSelected,
                    onSelected: (bool selected) {
                      setState(() {
                        if (selected) {
                          _selectedGenres.add(genre);
                        } else {
                          _selectedGenres.remove(genre);
                        }
                      });
                    },
                    selectedColor: const Color(0xFFD81B60).withOpacity(0.2),
                    backgroundColor: Colors.white.withOpacity(0.05),
                    labelStyle: TextStyle(
                      color: isSelected ? const Color(0xFFD81B60) : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? const Color(0xFFD81B60) : Colors.transparent,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
        // Movie results grid from Firestore
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('movies').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No movies found.', style: TextStyle(color: Colors.grey)));
              }

              // Client-side filtering logic based on search query and selected genres
              final query = _searchQuery.toLowerCase();
              final filteredDocs = snapshot.data!.docs.where((doc) {
                final movie = doc.data() as Map<String, dynamic>;
                final title = (movie['title'] ?? '').toString().toLowerCase();
                
                // Extract genres robustly (handles both String and List formats)
                List<String> movieGenres = [];
                final dynamic genreData = movie['genre'];
                if (genreData is String) {
                  movieGenres = genreData.split(',').map((e) => e.trim().toLowerCase()).toList();
                } else if (genreData is List) {
                  movieGenres = List<String>.from(genreData).map((e) => e.trim().toLowerCase()).toList();
                }
                
                final matchesSearch = title.contains(query);
                
                bool matchesGenre = _selectedGenres.isEmpty;
                if (!matchesGenre) {
                  // AND logic: movie must contain ALL selected genres
                  matchesGenre = _selectedGenres.every((selected) => 
                    movieGenres.contains(selected.toLowerCase())
                  );
                }
                
                return matchesSearch && matchesGenre;
              }).toList();

              if (filteredDocs.isEmpty) {
                 return const Center(child: Text('No movies match your criteria.', style: TextStyle(color: Colors.grey)));
              }

              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.65,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: filteredDocs.length,
                itemBuilder: (context, index) {
                  final movieDoc = filteredDocs[index];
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
          ),
        ),
      ],
    );
  }

  /*
  Purpose:
  Builds the user search interface that fetches matching users from Firestore.

  Used In:
  Second tab of the TabBarView.

  Parameters:
  None

  Returns:
  A Widget (StreamBuilder) showing a list of users matching the search query.
  */
  Widget _buildUserSearch() {
    // Shows a prompt if the search query is empty
    if (_searchQuery.isEmpty) {
      return const Center(child: Text('Search for friends...', style: TextStyle(color: Colors.grey)));
    }

    return StreamBuilder<QuerySnapshot>(
      // Firestore query for users whose username starts with the search query
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('username', isGreaterThanOrEqualTo: _searchQuery.toLowerCase())
          .where('username', isLessThanOrEqualTo: '${_searchQuery.toLowerCase()}\uf8ff')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)));
        
        // Excludes the current user from the search results
        final users = snapshot.data!.docs.where((doc) => doc.id != FirebaseAuth.instance.currentUser?.uid).toList();

        if (users.isEmpty) {
          return const Center(child: Text('No users found.', style: TextStyle(color: Colors.grey)));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          itemBuilder: (context, index) {
            final userData = users[index].data() as Map<String, dynamic>;
            final userId = users[index].id;
            return _buildUserTile(userData, userId);
          },
        );
      },
    );
  }

  /*
  Purpose:
  Renders an individual user tile in the search results.

  Used In:
  _buildUserSearch() as the item builder for ListView.

  Parameters:
  Map<String, dynamic> userData - Data of the user to display.
  String userId - Firestore ID of the user.

  Returns:
  A Widget (ListTile) representing the user.
  */
  Widget _buildUserTile(Map<String, dynamic> userData, String userId) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFD81B60).withOpacity(0.2),
          // Handles both URL and Base64 encoded profile images
          backgroundImage: userData['profileImageUrl'] != null && userData['profileImageUrl'] != ''
              ? (userData['profileImageUrl'].startsWith('http') 
                  ? NetworkImage(userData['profileImageUrl']) 
                  : MemoryImage(base64Decode(userData['profileImageUrl']))) as ImageProvider
              : null,
          child: userData['profileImageUrl'] == null || userData['profileImageUrl'] == ''
              ? const Icon(Icons.person, color: Color(0xFFD81B60))
              : null,
        ),
        title: Text(userData['fullName'] ?? 'User', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        subtitle: Text('@${userData['username']}', style: const TextStyle(color: Color(0xFF40C4FF))),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: () {
          // Navigates to user_profile_screen.dart
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => UserProfileScreen(userId: userId, userData: userData),
            ),
          );
        },
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END SEARCH SCREEN CLASS ------------------
