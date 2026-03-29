//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
//------------------ END IMPORTS ------------------

//------------------ REVIEW CARD WIDGET ------------------
/*
Purpose:
A custom widget that displays a summarized review card for a movie. 
It includes a poster, title, director, top comment, rating, and review count.

Used In:
home_screen.dart (under the 'REVIEWS' tab).

Parameters:
String title - The movie title.
String img - The movie poster image URL.
String director - The director's name.
String year - The movie release year.
double rating - Average rating of the movie.
int reviewCount - Total number of reviews for the movie.
String topComment - The most liked review text.
VoidCallback? onTap - Function to execute when the card is tapped.

Returns:
A StatelessWidget representing the summarized review card UI.
*/
class ReviewCard extends StatelessWidget {
  final String title;
  final String img;
  final String director;
  final String year;
  final double rating;
  final int reviewCount;
  final String topComment;
  final VoidCallback? onTap;

  const ReviewCard({
    super.key,
    required this.title,
    required this.img,
    required this.director,
    required this.year,
    required this.rating,
    required this.reviewCount,
    required this.topComment,
    this.onTap,
  });

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: const Color(0xFF14171A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            // Top Section (Poster, Title, Director, Top Comment)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Movie Poster Thumbnail
                  Container(
                    width: 70,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      image: img.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(img),
                              fit: BoxFit.cover,
                            )
                          : null,
                      color: Colors.white.withOpacity(0.05),
                    ),
                    child: img.isEmpty ? const Icon(Icons.movie, color: Colors.white24) : null,
                  ),
                  const SizedBox(width: 16),
                  // Movie Details and Top Comment
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                        ),
                        Text(
                          director,
                          style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        // Top Comment Snippet
                        Text(
                          topComment,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 13, fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Bottom Section (Rating and Review Count)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.02),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Star Rating Display
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Color(0xFFF28C00), size: 18),
                      const SizedBox(width: 4),
                      Text(
                        rating.toStringAsFixed(1),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                  // Number of reviews
                  Row(
                    children: [
                      const Icon(Icons.people_outline, color: Color(0xFF40C4FF), size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '$reviewCount reviews',
                        style: const TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
//------------------ END REVIEW CARD WIDGET ------------------
