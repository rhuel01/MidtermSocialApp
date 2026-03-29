//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//------------------ END IMPORTS ------------------

//------------------ ADMIN ADD MOVIE SCREEN CLASS ------------------
/*
Purpose:
Allows administrators to add a new movie to the platform or edit an existing one. 
Administrators can set the title, genres, release year, director, images, and description.

Used In:
home_screen.dart and movie_screen.dart (for editing).

Parameters:
String? movieId - Optional ID of the movie to edit.
Map<String, dynamic>? movieData - Optional data of the movie to edit.

Returns:
A StatefulWidget that renders the movie creation/editing form.
*/
class AdminAddMovieScreen extends StatefulWidget {
  final String? movieId;
  final Map<String, dynamic>? movieData;

  const AdminAddMovieScreen({super.key, this.movieId, this.movieData});

  @override
  State<AdminAddMovieScreen> createState() => _AdminAddMovieScreenState();
}

class _AdminAddMovieScreenState extends State<AdminAddMovieScreen> {
  //------------------ CONTROLLERS ------------------
  // Key to identify and validate the form
  final _formKey = GlobalKey<FormState>();
  // Controllers for various movie attribute input fields
  final _titleController = TextEditingController();
  final _imgController = TextEditingController();
  final _trailerController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _directorController = TextEditingController();
  final _yearController = TextEditingController();
  //------------------ END CONTROLLERS ------------------
  
  //------------------ STATE VARIABLES ------------------
  // List of genres currently selected for the movie
  List<String> _selectedGenres = [];
  // Indicates if a save operation is in progress
  bool _isLoading = false;

  // Predefined list of available genres
  final List<String> _genres = [
    'Action', 'Comedy', 'Drama', 'Horror', 'Sci-Fi', 
    'Romance', 'Thriller', 'Animation', 'Documentary'
  ];
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state, pre-filling data if editing an existing movie.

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
    if (widget.movieData != null) {
      _titleController.text = widget.movieData!['title'] ?? '';
      _imgController.text = widget.movieData!['img'] ?? '';
      _trailerController.text = widget.movieData!['trailerUrl'] ?? '';
      _descriptionController.text = widget.movieData!['description'] ?? '';
      _directorController.text = widget.movieData!['director'] ?? '';
      _yearController.text = widget.movieData!['year'] ?? '';
      
      // Handles both String and List formats for genres from Firestore
      final dynamic genreData = widget.movieData!['genre'];
      if (genreData is String && genreData.isNotEmpty) {
        _selectedGenres = genreData.split(',').map((e) => e.trim()).toList();
      } else if (genreData is List) {
        _selectedGenres = List<String>.from(genreData);
      }
    }
  }

  /*
  Purpose:
  Disposes of all controllers to free up resources.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _titleController.dispose();
    _imgController.dispose();
    _trailerController.dispose();
    _descriptionController.dispose();
    _directorController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Saves the movie data to Firestore (either creating a new doc or updating an existing one).

  Used In:
  Called when the 'POST MOVIE' or 'UPDATE MOVIE' button is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _saveMovie() async {
    // Validates form fields and genre selection
    if (!_formKey.currentState!.validate()) return;
    if (_selectedGenres.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one genre')),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Converts selected genres list to a comma-separated string for Firestore
    final String genreString = _selectedGenres.join(', ');

    // Prepares the movie data map
    final data = {
      'title': _titleController.text.trim(),
      'genre': genreString, 
      'img': _imgController.text.trim(),
      'trailerUrl': _trailerController.text.trim(),
      'description': _descriptionController.text.trim(),
      'director': _directorController.text.trim(),
      'year': _yearController.text.trim(),
      'createdAt': widget.movieData?['createdAt'] ?? FieldValue.serverTimestamp(),
    };

    try {
      if (widget.movieId == null) {
        // Creates a new movie document with initial values
        data['rating'] = 0.0;
        data['viewCount'] = 0; // Initialize play count
        await FirebaseFirestore.instance.collection('movies').add(data);
      } else {
        // Updates an existing movie document
        await FirebaseFirestore.instance.collection('movies').doc(widget.movieId).update(data);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      // Handles any database errors
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /*
  Purpose:
  Shows a bottom sheet with a checklist of genres for selection.

  Used In:
  Called when the genre selection area is tapped.

  Parameters:
  None

  Returns:
  void
  */
  void _showGenreSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF14171A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('SELECT GENRES', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.builder(
                    itemCount: _genres.length,
                    itemBuilder: (context, index) {
                      final genre = _genres[index];
                      final isSelected = _selectedGenres.contains(genre);
                      return CheckboxListTile(
                        title: Text(genre),
                        value: isSelected,
                        activeColor: const Color(0xFFF28C00),
                        onChanged: (bool? value) {
                          // Updates selection state inside the modal
                          setModalState(() {
                            if (value == true) {
                              if (!_selectedGenres.contains(genre)) {
                                _selectedGenres.add(genre);
                              }
                            } else {
                              _selectedGenres.remove(genre);
                            }
                          });
                          // Triggers a rebuild of the main screen to show updated genres
                          setState(() {}); 
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF28C00),
                      minimumSize: const Size(double.infinity, 45),
                    ),
                    child: const Text('DONE', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            );
          }
        );
      },
    );
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF08090A),
      appBar: AppBar(
        title: Text(widget.movieId == null ? 'ADD NEW MOVIE' : 'EDIT MOVIE',
            style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Movie Title Field
              _buildTextField(_titleController, 'Movie Title', Icons.movie),
              
              const Text('Genres', style: TextStyle(color: Colors.grey, fontSize: 12)),
              const SizedBox(height: 8),
              // Genre Selection Area
              GestureDetector(
                onTap: _showGenreSelector,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.category, color: const Color(0xFFF28C00), size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedGenres.isEmpty ? 'Select Genres' : _selectedGenres.join(', '),
                          style: TextStyle(color: _selectedGenres.isEmpty ? Colors.grey : Colors.white),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, color: Colors.grey),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Other Movie Detail Fields
              _buildTextField(_yearController, 'Release Year', Icons.calendar_today, keyboardType: TextInputType.number),
              _buildTextField(_directorController, 'Director', Icons.person),
              _buildTextField(_imgController, 'Poster Image URL', Icons.image),
              _buildTextField(_trailerController, 'Trailer URL', Icons.play_circle_fill),
              _buildTextField(_descriptionController, 'Description', Icons.description, maxLines: 5),
              const SizedBox(height: 30),
              // Submit Button or Loading Indicator
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)))
                  : ElevatedButton(
                      onPressed: _saveMovie,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF28C00),
                        foregroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(widget.movieId == null ? 'POST MOVIE' : 'UPDATE MOVIE',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  //------------------ UI WIDGETS ------------------

  /*
  Purpose:
  Creates a styled TextField for the admin movie form.

  Used In:
  Called inside the build method for various movie attribute inputs.

  Parameters:
  TextEditingController controller - Field controller.
  String label - Placeholder label text.
  IconData icon - Prefix icon.
  TextInputType keyboardType - Keyboard type to display.
  int maxLines - Max input lines.

  Returns:
  A Widget containing the styled TextFormField.
  */
  Widget _buildTextField(TextEditingController controller, String label, IconData icon,
      {TextInputType keyboardType = TextInputType.text, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.grey),
          prefixIcon: Icon(icon, color: const Color(0xFFF28C00)),
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        ),
        validator: (value) => value == null || value.isEmpty ? 'Required' : null,
      ),
    );
  }
  //------------------ END UI WIDGETS ------------------
}
//------------------ END ADMIN ADD MOVIE SCREEN CLASS ------------------
