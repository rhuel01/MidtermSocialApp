//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
//------------------ END IMPORTS ------------------

//------------------ LIST CARD WIDGET ------------------
/*
Purpose:
A custom widget that displays a stylized card for a movie list. 
It features a background image, a title, a category badge, and the author's name.

Used In:
home_screen.dart and all_lists_screen.dart.

Parameters:
String title - The title of the movie list.
List<Color> colors - Colors used for the 'LIST' badge gradient.
String imageUrl - URL for the card's background image.
String author - The name of the person who created the list.
VoidCallback? onTap - Function to execute when the card is tapped.

Returns:
A StatelessWidget representing the list card UI.
*/
class ListCard extends StatelessWidget {
  final String title;
  final List<Color> colors;
  final String imageUrl;
  final String author;
  final VoidCallback? onTap;

  const ListCard({
    super.key,
    required this.title,
    required this.colors,
    required this.imageUrl,
    required this.author,
    this.onTap,
  });

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        // Sets a background image if provided, otherwise a placeholder color
        image: imageUrl.isNotEmpty ? DecorationImage(
          image: NetworkImage(imageUrl),
          fit: BoxFit.cover,
          // Darkens the image for better text contrast
          colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.4), BlendMode.darken),
        ) : null,
        color: imageUrl.isEmpty ? Colors.white.withOpacity(0.05) : null,
      ),
      child: InkWell(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            // Bottom-to-top gradient for text readability
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black.withOpacity(0.8), Colors.transparent],
              ),
            ),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 'LIST' Badge with custom gradient colors
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: colors),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('LIST', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
                const Spacer(),
                // List Title
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                const SizedBox(height: 8),
                // Author Information
                Row(
                  children: [
                    const CircleAvatar(radius: 8, backgroundColor: Colors.grey),
                    const SizedBox(width: 8),
                    Text('By $author', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
//------------------ END LIST CARD WIDGET ------------------
