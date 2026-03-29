//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//------------------ END IMPORTS ------------------

//------------------ MOVIE POSTER WIDGET ------------------
/*
Purpose:
A custom widget that displays a movie poster with its title and rating. 
It is designed to be used within grids or lists where multiple movies are shown.
Now supports real-time average rating and review count calculation from reviews.

Used In:
home_screen.dart, search_screen.dart, movie_list_detail_screen.dart, and popular_movies_screen.dart.

Parameters:
String movieId - The ID of the movie to fetch real-time ratings for.
String title - The title of the movie.
String rating - The default movie's rating (fallback).
String imageUrl - URL for the movie poster image.
VoidCallback? onTap - Function to execute when the poster is tapped.
bool showReviewCount - Whether to show the number of reviews as a badge.

Returns:
A StatelessWidget representing the movie poster UI.
*/
class MoviePoster extends StatelessWidget {
  final String movieId;
  final String title;
  final String rating;
  final String imageUrl;
  final VoidCallback? onTap;
  final bool showReviewCount;

  const MoviePoster({
    super.key,
    required this.movieId,
    required this.title,
    required this.rating,
    required this.imageUrl,
    this.onTap,
    this.showReviewCount = false,
  });

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white.withOpacity(0.05),
          // Sets the movie image as the background of the container
          image: imageUrl.isNotEmpty
              ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
              : null,
        ),
        child: Container(
          // Applies a gradient overlay to make the bottom text readable
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
            ),
          ),
          padding: const EdgeInsets.all(8),
          alignment: Alignment.bottomLeft,
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('reviews')
                .where('movieId', isEqualTo: movieId)
                .snapshots(),
            builder: (context, snapshot) {
              double displayRating = double.tryParse(rating) ?? 0.0;
              int reviewCount = 0;
              
              if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
                reviewCount = snapshot.data!.docs.length;
                double total = 0;
                for (var doc in snapshot.data!.docs) {
                  total += (doc.data() as Map<String, dynamic>)['rating']?.toDouble() ?? 0.0;
                }
                displayRating = total / reviewCount;
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Optional Review Count Badge
                  if (showReviewCount && reviewCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      margin: const EdgeInsets.only(bottom: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF28C00).withOpacity(0.8),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '$reviewCount reviews',
                        style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.black),
                      ),
                    ),
                  // Movie Title Text
                  Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white), maxLines: 1),
                  // Movie Rating Row (Star Icon + Real-time Average Rating)
                  Row(
                    children: [
                      const Icon(Icons.star, color: Color(0xFFF28C00), size: 10),
                      const SizedBox(width: 4),
                      Text(
                        displayRating.toStringAsFixed(1), 
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white70)
                      ),
                    ],
                  ),
                ],
              );
            }
          ),
        ),
      ),
    );
  }
}
//------------------ END MOVIE POSTER WIDGET ------------------
