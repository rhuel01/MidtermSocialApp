//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
//------------------ END IMPORTS ------------------

//------------------ FRIEND SCREEN CLASS ------------------
/*
Purpose:
Displays a static placeholder list of friends for the user.

Used In:
Currently a standalone screen, intended for future social features.

Parameters:
None

Returns:
A StatelessWidget representing the friends list screen.
*/
class FriendScreen extends StatelessWidget {
  const FriendScreen({super.key});

  //------------------ BUILD METHOD ------------------
  /*
  Purpose:
  Builds the main UI for the Friends Screen.
  
  Used In:
  Internal Flutter lifecycle method.
  
  Parameters:
  BuildContext context - The location of the widget in the widget tree.
  
  Returns:
  A Scaffold widget containing the friends list.
  */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('FRIENDS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        backgroundColor: Colors.transparent,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 10, // Placeholder count
        itemBuilder: (context, index) => _buildFriendTile(index),
      ),
    );
  }
  //------------------ END BUILD METHOD ------------------

  //------------------ UI WIDGETS ------------------
  /*
  Purpose:
  Builds an individual list tile for a friend placeholder.

  Used In:
  Called inside the ListView.builder of the build method.

  Parameters:
  int index - The index of the item in the list.

  Returns:
  A Container widget representing the friend tile.
  */
  Widget _buildFriendTile(int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF14171A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          // Friend Avatar Placeholder
          CircleAvatar(
            radius: 25,
            backgroundColor: Colors.primaries[index % Colors.primaries.length],
            child: Text('F${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          // Friend Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Friend ${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('Last active 5m ago', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
              ],
            ),
          ),
          // Chat Action Button
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline, color: Color(0xFF40C4FF)),
            onPressed: () {
              // Action for opening chat (Not implemented)
            },
          ),
        ],
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END FRIEND SCREEN CLASS ------------------
