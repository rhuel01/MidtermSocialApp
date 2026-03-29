//------------------ IMPORTS ------------------
import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../services/database_service.dart';
//------------------ END IMPORTS ------------------

//------------------ ADD REVIEWS SCREEN CLASS ------------------
/*
Purpose:
Provides a form for users to log a film they watched, add a rating, 
write a review, and set various flags (liked, first-time watch, spoilers).
Now supports uploading a picture or video (stored as Base64 in Firestore).

Used In:
MainNavigation (main.dart) as the central 'Add' tab, and can also be 
called from other screens with initial movie data.

Parameters:
String? initialMovieId - Optional pre-selected movie ID.
String? initialMovieTitle - Optional pre-selected movie title.
String? initialMovieImg - Optional pre-selected movie image URL.

Returns:
A StatefulWidget that renders the movie logging/review form.
*/
class AddReviewsScreen extends StatefulWidget {
  final String? initialMovieId;
  final String? initialMovieTitle;
  final String? initialMovieImg;
  final String? initialMovieDirector;

  const AddReviewsScreen({
    super.key,
    this.initialMovieId,
    this.initialMovieTitle,
    this.initialMovieImg,
    this.initialMovieDirector,
  });

  @override
  State<AddReviewsScreen> createState() => _AddReviewsScreenState();
}

class _AddReviewsScreenState extends State<AddReviewsScreen> {
  //------------------ CONTROLLERS ------------------
  // Controller for the film search field
  final TextEditingController _searchController = TextEditingController();
  // Controller for the main review text area
  final TextEditingController _reviewController = TextEditingController();
  // Controller for the tags input field
  final TextEditingController _tagsController = TextEditingController();
  // Service to handle database operations
  final DatabaseService _dbService = DatabaseService();
  // Image picker for media upload
  final ImagePicker _picker = ImagePicker();
  // Video player controller for previewing videos
  VideoPlayerController? _videoController;
  //------------------ END CONTROLLERS ------------------
  
  //------------------ STATE VARIABLES ------------------
  // Currently selected movie details
  String? _selectedMovieId;
  String? _selectedMovieTitle;
  String? _selectedMovieImg;
  String? _selectedMovieDirector;
  
  // Review specific data
  double _rating = 0;
  bool _isLiked = false;
  DateTime _selectedDate = DateTime.now();
  final List<String> _tags = [];
  
  // Media variables
  File? _mediaFile;
  String? _mediaType; // 'image' or 'video'

  // Flags for the review
  bool _isFirstTimeWatch = false;
  bool _hasSpoilers = false;
  // Indicates if the review is currently being saved to Firestore
  bool _isSaving = false;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state with optional pre-selected movie data.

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
    _selectedMovieId = widget.initialMovieId;
    _selectedMovieTitle = widget.initialMovieTitle;
    _selectedMovieImg = widget.initialMovieImg;
    _selectedMovieDirector = widget.initialMovieDirector;
  }

  /*
  Purpose:
  Disposes of all text controllers when the screen is closed.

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
    _reviewController.dispose();
    _tagsController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Opens the image picker to select a photo or video from the gallery.

  Parameters:
  bool isVideo - Whether to pick a video or an image.
  */
  Future<void> _pickMedia(bool isVideo) async {
    try {
      final XFile? pickedFile = isVideo 
          ? await _picker.pickVideo(source: ImageSource.gallery)
          : await _picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        setState(() {
          _mediaFile = File(pickedFile.path);
          _mediaType = isVideo ? 'video' : 'image';
        });

        if (isVideo) {
          _videoController?.dispose();
          _videoController = VideoPlayerController.file(_mediaFile!)
            ..initialize().then((_) {
              setState(() {});
              _videoController?.play();
              _videoController?.setLooping(true);
            });
        } else {
          _videoController?.dispose();
          _videoController = null;
        }
      }
    } catch (e) {
      debugPrint('Error picking media: $e');
    }
  }

  /*
  Purpose:
  Adds a tag to the list of review tags, ensuring it starts with '#'.

  Used In:
  Called when the user submits a tag in the tags TextField.

  Parameters:
  String tag - The tag text entered by the user.

  Returns:
  void
  */
  void _addTag(String tag) {
    if (tag.trim().isNotEmpty) {
      setState(() {
        String formattedTag = tag.trim().startsWith('#') ? tag.trim() : '#${tag.trim()}';
        if (!_tags.contains(formattedTag)) _tags.add(formattedTag);
        _tagsController.clear();
      });
    }
  }

  /*
  Purpose:
  Clears all form fields and resets the state to its initial blank values.

  Used In:
  Called after a successful post or when the user closes the screen 
  if it's not part of a navigation stack.

  Parameters:
  None

  Returns:
  void
  */
  void _resetForm() {
    setState(() {
      _selectedMovieId = null;
      _selectedMovieTitle = null;
      _selectedMovieImg = null;
      _selectedMovieDirector = null;
      _searchController.clear();
      _reviewController.clear();
      _tagsController.clear();
      _rating = 0;
      _isLiked = false;
      _tags.clear();
      _isFirstTimeWatch = false;
      _hasSpoilers = false;
      _selectedDate = DateTime.now();
      _mediaFile = null;
      _mediaType = null;
      _videoController?.dispose();
      _videoController = null;
    });
  }

  /*
  Purpose:
  Validates and saves the review to the 'reviews' collection in Firestore. 
  Also adds an entry to the 'activity' collection.
  Handles converting media to Base64 for Firestore storage.

  Used In:
  Called when the 'Check' icon in the AppBar is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _saveReview() async {
    // Basic validation: Movie and Rating are required
    if (_selectedMovieTitle == null || _rating == 0 || _selectedMovieId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a movie and rating')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      // Checks if the user has already reviewed this movie to prevent duplicates
      final existingReview = await FirebaseFirestore.instance
          .collection('reviews')
          .where('movieId', isEqualTo: _selectedMovieId)
          .where('userId', isEqualTo: user.uid)
          .get();

      if (existingReview.docs.isNotEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You have already reviewed this movie.'), backgroundColor: Colors.orange),
          );
        }
        setState(() => _isSaving = false);
        return;
      }

      // Convert media to Base64 if exists
      String? mediaBase64;
      if (_mediaFile != null && await _mediaFile!.exists()) {
        final bytes = await _mediaFile!.readAsBytes();
        
        // Check size: Firestore limit is 1MB total for document
        // We warn if it's over ~800KB to be safe with other fields
        if (bytes.lengthInBytes > 800000) {
           throw Exception('File too large! Must be under 1MB for Firestore. Try a smaller image.');
        }
        
        mediaBase64 = base64Encode(bytes);
      }

      // Fetches current user info for the review document
      final userDoc = await _dbService.getUserDoc(user.uid);
      final data = userDoc.data() as Map<String, dynamic>?;
      final username = data?['username'] ?? user.email?.split('@')[0] ?? 'Anonymous';
      final profileImg = data?['profileImageUrl'] ?? '';

      // Saves the review document
      await FirebaseFirestore.instance.collection('reviews').add({
        'movieId': _selectedMovieId,
        'movieTitle': _selectedMovieTitle,
        'movieImg': _selectedMovieImg,
        'director': _selectedMovieDirector ?? 'Unknown Director',
        'userId': user.uid,
        'username': username,
        'userProfileImg': profileImg,
        'rating': _rating,
        'reviewText': _reviewController.text.trim(),
        'date': _selectedDate,
        'tags': _tags,
        'isLiked': _isLiked,
        'firstTimeWatch': _isFirstTimeWatch,
        'hasSpoilers': _hasSpoilers,
        'timestamp': FieldValue.serverTimestamp(),
        'likeCount': 0,
        'mediaUrl': mediaBase64, // Storing Base64 string directly
        'mediaType': _mediaType,
      });

      // Logs the activity for the social feed
      await FirebaseFirestore.instance.collection('activity').add({
        'fromUserId': user.uid,
        'fromUsername': username,
        'type': 'review',
        'message': 'reviewed $_selectedMovieTitle',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Review Posted!')));
        // Navigates back if possible, otherwise resets the form
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          _resetForm();
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    const bgColor = Color(0xFF0F1217); 
    const rowColor = Color(0xFF1C222E);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        // Close button to exit the screen
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              _resetForm();
            }
          },
        ),
        centerTitle: true,
        title: const Text('I Watched', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18)),
        // Action button to save the review
        actions: [
          IconButton(
            icon: _isSaving 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.check, color: Colors.white, size: 28),
            onPressed: _saveReview,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Movie Selection Section (Shown if no movie is selected)
            if (_selectedMovieTitle == null)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Movie search input
                    TextField(
                      controller: _searchController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search for a film...',
                        hintStyle: const TextStyle(color: Colors.white24),
                        prefixIcon: const Icon(Icons.search, color: Colors.white24),
                        filled: true,
                        fillColor: rowColor,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                      ),
                      onChanged: (val) => setState(() {}),
                    ),
                    // Search results dropdown
                    if (_searchController.text.isNotEmpty)
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('movies')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const SizedBox.shrink();
                          
                          // Simple client-side search filtering
                          final results = snapshot.data!.docs.where((doc) {
                            final title = (doc.data() as Map<String, dynamic>)['title']?.toString().toLowerCase() ?? '';
                            return title.contains(_searchController.text.toLowerCase());
                          }).take(5).toList();

                          if (results.isEmpty) return const Padding(padding: EdgeInsets.all(16), child: Text('No movies found.', style: TextStyle(color: Colors.white24)));

                          return Container(
                            margin: const EdgeInsets.only(top: 8),
                            decoration: BoxDecoration(color: rowColor, borderRadius: BorderRadius.circular(8)),
                            child: Column(
                              children: results.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                return ListTile(
                                  leading: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: Image.network(data['img'] ?? '', width: 40, height: 60, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.movie, color: Colors.white24)),
                                  ),
                                  title: Text(data['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  subtitle: Text(data['year'] ?? '', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                  onTap: () => setState(() {
                                    _selectedMovieId = doc.id;
                                    _selectedMovieTitle = data['title'];
                                    _selectedMovieImg = data['img'];
                                    _selectedMovieDirector = data['director'];
                                  }),
                                );
                              }).toList(),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),

            // Header for Selected Movie
            if (_selectedMovieTitle != null)
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.black26,
                child: Row(
                  children: [
                    if (_selectedMovieImg != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.network(_selectedMovieImg!, width: 40, height: 60, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.movie, size: 40)),
                      ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_selectedMovieTitle!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                          if (_selectedMovieDirector != null)
                            Text(_selectedMovieDirector!, style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                        ],
                      ),
                    ),
                    // Button to clear selection and pick another movie
                    IconButton(icon: const Icon(Icons.edit, color: Colors.white24, size: 18), onPressed: () => setState(() {
                      _selectedMovieTitle = null;
                      _selectedMovieId = null;
                      _selectedMovieDirector = null;
                    })),
                  ],
                ),
              ),

            // Watch Date Selection
            _buildRow(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Date', style: TextStyle(color: Colors.white54, fontSize: 15)),
                  Text(DateFormat('EEEE d MMMM yyyy').format(_selectedDate), style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),

            // Rating and Like Section
            _buildRow(
              child: Row(
                children: [
                  const Text('Rate', style: TextStyle(color: Colors.white54, fontSize: 13)),
                  const SizedBox(width: 12),
                  // Star Rating Row
                  ...List.generate(5, (index) => GestureDetector(
                    onTap: () => setState(() => _rating = index + 1.0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(index < _rating ? Icons.star : Icons.star_border, color: const Color(0xFFF28C00), size: 36),
                    ),
                  )),
                  const Spacer(),
                  // Like Toggle
                  Column(
                    children: [
                      GestureDetector(
                        onTap: () => setState(() => _isLiked = !_isLiked),
                        child: Icon(_isLiked ? Icons.favorite : Icons.favorite_border, color: _isLiked ? Colors.orange : Colors.white24, size: 32),
                      ),
                      const Text('Like', style: TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),

            // Review Content Input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                controller: _reviewController,
                maxLines: null,
                style: const TextStyle(color: Colors.white, fontSize: 16),
                decoration: const InputDecoration(hintText: 'Add review...', hintStyle: TextStyle(color: Colors.white24), border: InputBorder.none),
              ),
            ),

            // Media Selection Section
            _buildRow(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Add Media (Max 1MB)', style: TextStyle(color: Colors.white54, fontSize: 15)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildMediaButton(Icons.image, 'Photo', () => _pickMedia(false)),
                      const SizedBox(width: 16),
                      _buildMediaButton(Icons.videocam, 'Video', () => _pickMedia(true)),
                    ],
                  ),
                  if (_mediaFile != null) ...[
                    const SizedBox(height: 16),
                    Stack(
                      alignment: Alignment.topRight,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.black,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: _mediaType == 'image'
                                ? Image.file(_mediaFile!, fit: BoxFit.cover)
                                : (_videoController != null && _videoController!.value.isInitialized
                                    ? AspectRatio(
                                        aspectRatio: _videoController!.value.aspectRatio,
                                        child: VideoPlayer(_videoController!),
                                      )
                                    : const Center(child: CircularProgressIndicator())),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.cancel, color: Colors.white),
                          onPressed: () => setState(() {
                            _mediaFile = null;
                            _mediaType = null;
                            _videoController?.dispose();
                            _videoController = null;
                          }),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const Divider(color: Colors.white10),

            // Tags Input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _tagsController,
                onSubmitted: _addTag,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: 'Add tags...', hintStyle: TextStyle(color: Colors.white24), border: InputBorder.none),
              ),
            ),

            // Display Added Tags
            if (_tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(spacing: 8, children: _tags.map((tag) => Chip(label: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 12)), backgroundColor: Colors.white10)).toList()),
              ),

            const Divider(color: Colors.white10),

            const SizedBox(height: 20),
            // Toggles for First-time watch and Spoilers
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildToggle(Icons.sync, 'First-time watch', _isFirstTimeWatch, () => setState(() => _isFirstTimeWatch = !_isFirstTimeWatch)),
                _buildToggle(Icons.theater_comedy, 'Contains spoilers', _hasSpoilers, () => setState(() => _hasSpoilers = !_hasSpoilers)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Builds a button for media selection.
  */
  Widget _buildMediaButton(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1C222E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFFF28C00), size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  /*
  Purpose:
  Wraps a child widget in a stylized row container with a bottom border.

  Used In:
  build() method for Date and Rating sections.

  Parameters:
  Widget child - The widget to be wrapped.

  Returns:
  A Container widget.
  */
  Widget _buildRow({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Colors.white10))),
      child: child,
    );
  }

  /*
  Purpose:
  Creates a stylized toggle icon with a label.

  Used In:
  build() method for spoiler and first-time watch flags.

  Parameters:
  IconData icon - The icon to display.
  String label - The text label under the icon.
  bool active - Whether the toggle is currently active.
  VoidCallback onTap - Function to call when tapped.

  Returns:
  A GestureDetector containing the toggle UI.
  */
  Widget _buildToggle(IconData icon, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: active ? const Color(0xFFF28C00) : Colors.white24, size: 36),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: active ? Colors.white : Colors.white24, fontSize: 11)),
        ],
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END ADD REVIEWS SCREEN CLASS ------------------
