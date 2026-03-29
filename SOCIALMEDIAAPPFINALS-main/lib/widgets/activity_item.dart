//------------------ IMPORTS ------------------
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
//------------------ END IMPORTS ------------------

//------------------ ACTIVITY ITEM WIDGET ------------------
/*
Purpose:
A custom widget that displays an individual social activity entry. 
It shows a user's avatar, their name, the action they performed, and a timestamp.

Used In:
activity_screen.dart (within the activity feed).

Parameters:
String user - The name of the user who performed the activity.
String action - The description of the activity (e.g., 'started following you').
dynamic timestamp - The time the activity occurred (usually a Firestore Timestamp).
IconData icon - An icon representing the type of activity.
Color iconColor - The color for the activity icon or avatar border.
String? profileImg - Optional URL or Base64 string for the user's profile image.
VoidCallback? onProfileTap - Function to execute when the user's avatar is tapped.

Returns:
A StatelessWidget representing the activity item UI.
*/
class ActivityItem extends StatelessWidget {
  final String user;
  final String action;
  final dynamic timestamp;
  final IconData icon;
  final Color iconColor;
  final String? profileImg;
  final VoidCallback? onProfileTap;

  const ActivityItem({
    super.key,
    required this.user,
    required this.action,
    required this.timestamp,
    required this.icon,
    required this.iconColor,
    this.profileImg,
    this.onProfileTap,
  });

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    //------------------ VARIABLES ------------------
    // Default timestamp display
    String timeStr = 'Just now';
    
    // Formats the Firestore timestamp into a readable date and time string
    if (timestamp != null && timestamp is Timestamp) {
      final date = timestamp.toDate();
      timeStr = DateFormat('MMM d, h:mm a').format(date);
    }

    final String? pImg = profileImg;
    //------------------ END VARIABLES ------------------

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: Row(
        children: [
          // User Avatar Section
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Gradient border matching the activity type color
                gradient: LinearGradient(
                  colors: [iconColor.withOpacity(0.5), iconColor],
                ),
              ),
              child: CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF08090A),
                // Handles both Base64 strings and URLs for the profile image
                backgroundImage: (pImg != null && pImg != '' && !pImg.startsWith('http'))
                    ? MemoryImage(base64Decode(pImg)) 
                    : (pImg != null && pImg.startsWith('http') ? NetworkImage(pImg) : null) as ImageProvider?,
                // Shows the activity icon as a fallback if no image is available
                child: (pImg == null || pImg == '') 
                    ? Icon(icon, color: Colors.white, size: 18) : null,
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Activity Description and Timestamp Section
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    children: [
                      // User Name
                      TextSpan(
                        text: user, 
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF40C4FF))
                      ),
                      // Action Description
                      TextSpan(text: ' $action'),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                // Formatted Timestamp
                Text(timeStr, style: const TextStyle(color: Colors.grey, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
//------------------ END ACTIVITY ITEM WIDGET ------------------
