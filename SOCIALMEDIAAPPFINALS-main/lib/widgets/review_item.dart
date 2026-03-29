//------------------ IMPORTS ------------------
import 'dart:convert';
import 'dart:ui';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
//------------------ END IMPORTS ------------------

//------------------ REVIEW ITEM WIDGET ------------------
/*
Purpose:
A custom widget that renders an individual review entry in a list. 
It supports voting, navigating to profiles, and displaying/posting replies.
It also supports spoiler blurring with an unblur option.
Now supports displaying uploaded images and videos (Base64).
Supports adding images to replies and full-screen image viewing.

Used In:
movie_screen.dart and movie_all_reviews_screen.dart.

Parameters:
String reviewId - The ID of the review.
Map<String, dynamic> data - The review data map.
String currentUid - The ID of the logged-in user.
Function onVote - Callback for upvote/downvote actions.
Function onNavigateToUser - Callback to navigate to a user's profile.
String? activeReplyId - The ID of the review currently showing a reply input.
Function(String) onToggleReply - Callback to toggle the reply input field.
TextEditingController replyController - Controller for the reply text field.
Function(String?) onPostReply - Callback to submit a reply (now with optional media).
Widget repliesList - The widget displaying nested replies.
String Function(Timestamp?) getTimeAgo - Function to format timestamps.

Returns:
A StatefulWidget representing the review item UI.
*/
class ReviewItem extends StatefulWidget {
  final String reviewId;
  final Map<String, dynamic> data;
  final String currentUid;
  final Function(String, String, Map<String, dynamic>, bool) onVote;
  final Function(String) onNavigateToUser;
  final String? activeReplyId;
  final Function(String) onToggleReply;
  final TextEditingController replyController;
  final Function(String?) onPostReply; // Updated to accept media string
  final Widget repliesList;
  final String Function(Timestamp?) getTimeAgo;

  const ReviewItem({
    super.key,
    required this.reviewId,
    required this.data,
    required this.currentUid,
    required this.onVote,
    required this.onNavigateToUser,
    required this.activeReplyId,
    required this.onToggleReply,
    required this.replyController,
    required this.onPostReply,
    required this.repliesList,
    required this.getTimeAgo,
  });

  @override
  State<ReviewItem> createState() => _ReviewItemState();
}

class _ReviewItemState extends State<ReviewItem> {
  bool _isRevealed = false;
  VideoPlayerController? _videoController;
  String? _replyMediaBase64;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    // Initially revealed if it doesn't have spoilers
    _isRevealed = !(widget.data['hasSpoilers'] ?? false);
    
    // Initialize video controller if there is a video
    if (widget.data['mediaType'] == 'video' && widget.data['mediaUrl'] != null && !widget.data['mediaUrl'].toString().startsWith('data:')) {
       // Note: Base64 video playback is complex, usually we'd need a temp file
       // If it's a URL, use networkUrl
       if (widget.data['mediaUrl'].toString().startsWith('http')) {
          _videoController = VideoPlayerController.networkUrl(Uri.parse(widget.data['mediaUrl']))
            ..initialize().then((_) {
              setState(() {});
            });
       }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _pickReplyImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (image != null) {
      final bytes = await image.readAsBytes();
      if (bytes.lengthInBytes > 800000) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Image too large. Max 800KB.')));
        return;
      }
      setState(() {
        _replyMediaBase64 = base64Encode(bytes);
      });
    }
  }

  void _showFullScreenImage(String base64String) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: const CloseButton(color: Colors.white)),
          body: Center(
            child: InteractiveViewer(
              child: Image.memory(base64Decode(base64String)),
            ),
          ),
        ),
      ),
    );
  }

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    // Extracting relevant data from the map
    final String reviewerId = widget.data['userId'] ?? '';
    final int upCount = widget.data['upCount'] ?? 0;
    final int downCount = widget.data['downCount'] ?? 0;
    final List upvoted = widget.data['upvotedByUsers'] ?? [];
    final List downvoted = widget.data['downvotedByUsers'] ?? [];
    final Timestamp? timestamp = widget.data['timestamp'] as Timestamp?;
    final bool hasSpoilers = widget.data['hasSpoilers'] ?? false;
    final String? mediaUrl = widget.data['mediaUrl'];
    final String? mediaType = widget.data['mediaType'];

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reviewer's Avatar
          GestureDetector(
            onTap: () => widget.onNavigateToUser(reviewerId),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white10,
              backgroundImage: widget.data['userProfileImg'] != null && widget.data['userProfileImg'] != '' 
                ? (widget.data['userProfileImg'].startsWith('http') ? NetworkImage(widget.data['userProfileImg']) : MemoryImage(base64Decode(widget.data['userProfileImg']))) as ImageProvider 
                : null,
              child: widget.data['userProfileImg'] == null || widget.data['userProfileImg'] == '' ? const Icon(Icons.person, size: 16, color: Colors.white54) : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Review Header
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => widget.onNavigateToUser(reviewerId),
                      child: Text(widget.data['username'] ?? 'Anonymous', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                    const SizedBox(width: 8),
                    Text('• ${widget.getTimeAgo(timestamp)}', style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 12)),
                    const Spacer(),
                    Row(children: List.generate(5, (i) => Icon(Icons.star, size: 10, color: i < (widget.data['rating'] ?? 0) ? const Color(0xFFF28C00) : Colors.white10))),
                  ],
                ),
                const SizedBox(height: 4),

                if (hasSpoilers)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('This review may contain spoilers.', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12, fontStyle: FontStyle.italic)),
                  ),

                // Main Content
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: (hasSpoilers && !_isRevealed) ? 70 : 0, minWidth: double.infinity),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (widget.data['reviewText'] != null && widget.data['reviewText'].isNotEmpty)
                            Text(widget.data['reviewText'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4)),
                          if (mediaUrl != null && mediaUrl.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: mediaType == 'image' ? () => _showFullScreenImage(mediaUrl) : null,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  width: double.infinity,
                                  height: 250, // Fixed height for consistency
                                  color: Colors.white.withOpacity(0.05),
                                  child: mediaType == 'image'
                                      ? (mediaUrl.startsWith('http') 
                                          ? Image.network(mediaUrl, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)) 
                                          : Image.memory(base64Decode(mediaUrl), fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image)))
                                      : _buildVideoPlayer(),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (hasSpoilers && !_isRevealed)
                        Positioned.fill(
                          child: ClipRRect(
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
                              child: Container(
                                color: Colors.black.withOpacity(0.4),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('Click to see content', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
                                    const SizedBox(height: 8),
                                    TextButton(
                                      onPressed: () => setState(() => _isRevealed = true),
                                      style: TextButton.styleFrom(backgroundColor: const Color(0xFFF08B00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                                      child: const Text('VIEW', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 1.5)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),
                // Action Buttons
                Row(
                  children: [
                    _buildVoteControl('reviews', widget.reviewId, widget.data, upCount - downCount, upvoted.contains(widget.currentUid), downvoted.contains(widget.currentUid)),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => widget.onToggleReply(widget.reviewId),
                      child: const Row(
                        children: [
                          Icon(Icons.mode_comment_outlined, size: 14, color: Color(0xFF9CA3AF)),
                          SizedBox(width: 6),
                          Text('Reply', style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (widget.activeReplyId == widget.reviewId) _buildReplyInput(),
                widget.repliesList,
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPlayer() {
    if (_videoController != null && _videoController!.value.isInitialized) {
      return Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(aspectRatio: _videoController!.value.aspectRatio, child: VideoPlayer(_videoController!)),
          IconButton(
            icon: Icon(_videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 40),
            onPressed: () => setState(() => _videoController!.value.isPlaying ? _videoController!.pause() : _videoController!.play()),
          ),
        ],
      );
    } else {
      return const Center(child: Icon(Icons.videocam, color: Colors.white24, size: 40));
    }
  }

  Widget _buildVoteControl(String path, String id, Map<String, dynamic> data, int score, bool isUp, bool isDown) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => widget.onVote(path, id, data, true),
          child: Icon(Icons.arrow_upward, size: 18, color: isUp ? const Color(0xFFD81B60) : const Color(0xFF9CA3AF)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(score.toString(), style: TextStyle(color: isUp ? const Color(0xFFD81B60) : (isDown ? const Color(0xFFFF5252) : Colors.white), fontWeight: FontWeight.bold, fontSize: 13)),
        ),
        GestureDetector(
          onTap: () => widget.onVote(path, id, data, false),
          child: Icon(Icons.arrow_downward, size: 18, color: isDown ? const Color(0xFFFF5252) : const Color(0xFF9CA3AF)),
        ),
      ],
    );
  }

  Widget _buildReplyInput() {
    return Column(
      children: [
        if (_replyMediaBase64 != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(base64Decode(_replyMediaBase64!), height: 100, width: 100, fit: BoxFit.cover),
                ),
                IconButton(icon: const Icon(Icons.cancel, color: Colors.white, size: 20), onPressed: () => setState(() => _replyMediaBase64 = null)),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(
            children: [
              IconButton(icon: const Icon(Icons.image_outlined, color: Colors.white54), onPressed: _pickReplyImage),
              Expanded(
                child: TextField(
                  controller: widget.replyController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Add a reply...',
                    hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                    filled: true,
                    fillColor: const Color(0xFF1A1A1B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.send, color: Color(0xFFD81B60)),
                onPressed: () {
                  widget.onPostReply(_replyMediaBase64);
                  setState(() => _replyMediaBase64 = null);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
