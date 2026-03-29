//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'movie_list_detail_screen.dart';
//------------------ END IMPORTS ------------------

//------------------ ALL LISTS SCREEN CLASS ------------------
/*
Purpose:
Displays a full-screen list of all recommended movie lists available in the app.

Used In:
Navigated to from the 'RECOMMENDED LISTS' header in home_screen.dart.

Parameters:
None

Returns:
A StatelessWidget that renders a list of movie lists.
*/
class AllListsScreen extends StatelessWidget {
  const AllListsScreen({super.key});

  //------------------ BUILD METHOD ------------------
  /*
  Purpose:
  Builds the main UI for the All Lists Screen.
  
  Used In:
  Internal Flutter lifecycle method.
  
  Parameters:
  BuildContext context - The build context.
  
  Returns:
  A Scaffold widget containing the list of movie lists.
  */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        // Custom branded title style
        title: const Text(
          'RECOMMENDED LISTS',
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
      // StreamBuilder listens for all movie list documents in Firestore
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('movie_lists').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          // Shows a loading indicator while fetching data
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final lists = snapshot.data!.docs;
          if (lists.isEmpty) return const Center(child: Text('No lists found.', style: TextStyle(color: Colors.grey)));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lists.length,
            itemBuilder: (context, index) {
              final listDoc = lists[index];
              final list = listDoc.data() as Map<String, dynamic>;
              
              return GestureDetector(
                onTap: () {
                  // Navigates to movie_list_detail_screen.dart when a list card is tapped
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MovieListDetailScreen(
                        listId: listDoc.id,
                        title: list['title'] ?? 'Untitled List',
                      ),
                    ),
                  );
                },
                child: Container(
                  height: 120,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    image: DecorationImage(
                      image: NetworkImage(list['imageUrl'] ?? ''),
                      fit: BoxFit.cover,
                      // Adds a darken effect to the background image for text readability
                      colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.4), BlendMode.darken),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      list['title'] ?? 'Untitled List',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
  //------------------ END BUILD METHOD ------------------
}
//------------------ END ALL LISTS SCREEN CLASS ------------------
