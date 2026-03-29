//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
//------------------ END IMPORTS ------------------

//------------------ ADMIN ADD LIST SCREEN CLASS ------------------
/*
Purpose:
Allows administrators to create or edit recommended movie lists. 
An admin can set a title, cover image, and select multiple movies to include in the list.

Used In:
home_screen.dart and movie_list_detail_screen.dart (for editing).

Parameters:
String? listId - Optional ID of the list to edit.
Map<String, dynamic>? listData - Optional data of the list to edit.

Returns:
A StatefulWidget that renders the list creation/editing form.
*/
class AdminAddListScreen extends StatefulWidget {
  final String? listId;
  final Map<String, dynamic>? listData;

  const AdminAddListScreen({super.key, this.listId, this.listData});

  @override
  State<AdminAddListScreen> createState() => _AdminAddListScreenState();
}

class _AdminAddListScreenState extends State<AdminAddListScreen> {
  //------------------ CONTROLLERS ------------------
  // Key to identify and validate the form
  final _formKey = GlobalKey<FormState>();
  // Controller for the list title
  final _titleController = TextEditingController();
  // Controller for the list cover image URL
  final _imgController = TextEditingController();
  // Controller for the search field in the movie picker
  final _searchController = TextEditingController();
  //------------------ END CONTROLLERS ------------------
  
  //------------------ STATE VARIABLES ------------------
  // List of movie document IDs selected for this list
  List<String> _selectedMovieIds = [];
  // List of movie data maps for the selected movies
  List<Map<String, dynamic>> _selectedMoviesData = [];
  // Indicates if a save operation is in progress
  bool _isLoading = false;
  //------------------ END STATE VARIABLES ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the state, pre-filling data if editing an existing list.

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
    if (widget.listData != null) {
      _titleController.text = widget.listData!['title'] ?? '';
      _imgController.text = widget.listData!['imageUrl'] ?? '';
      _selectedMovieIds = List<String>.from(widget.listData!['movieIds'] ?? []);
      _loadSelectedMovies();
    }
  }

  /*
  Purpose:
  Fetches full movie data from Firestore for all selected movie IDs.

  Used In:
  Called in initState when editing an existing list.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _loadSelectedMovies() async {
    if (_selectedMovieIds.isEmpty) return;
    
    final movies = await FirebaseFirestore.instance
        .collection('movies')
        .where(FieldPath.documentId, whereIn: _selectedMovieIds)
        .get();
    
    setState(() {
      _selectedMoviesData = movies.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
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
    _searchController.dispose();
    super.dispose();
  }

  /*
  Purpose:
  Saves the movie list to Firestore (either creating a new doc or updating an existing one).

  Used In:
  Called when the 'CREATE LIST' or 'UPDATE LIST' button is pressed.

  Parameters:
  None

  Returns:
  Future<void>
  */
  Future<void> _saveList() async {
    // Validates form fields and movie selection
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMovieIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one movie')),
      );
      return;
    }

    setState(() => _isLoading = true);

    // Prepares the data map for Firestore
    final data = {
      'title': _titleController.text.trim(),
      'imageUrl': _imgController.text.trim(),
      'movieIds': _selectedMovieIds,
      'createdBy': 'CineTrack',
      'createdAt': FieldValue.serverTimestamp(),
    };

    try {
      if (widget.listId == null) {
        // Creates a new list document
        await FirebaseFirestore.instance.collection('movie_lists').add(data);
      } else {
        // Updates the existing list document
        await FirebaseFirestore.instance.collection('movie_lists').doc(widget.listId).update(data);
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
  Shows a bottom sheet containing a searchable list of all movies for selection.

  Used In:
  Called when the 'Add Movies' button is pressed.

  Parameters:
  None

  Returns:
  void
  */
  void _showMoviePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F0F0F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.9,
              maxChildSize: 0.9,
              minChildSize: 0.5,
              expand: false,
              builder: (_, scrollController) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                    // Search bar inside the movie picker
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) => setModalState(() {}),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search movies...',
                          hintStyle: const TextStyle(color: Colors.grey),
                          prefixIcon: const Icon(Icons.search, color: Color(0xFFF28C00)),
                          filled: true,
                          fillColor: Colors.white.withOpacity(0.05),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    // StreamBuilder listens to the all-movies collection
                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('movies').snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                          
                          // Simple search filtering
                          final query = _searchController.text.toLowerCase();
                          final docs = snapshot.data!.docs.where((doc) {
                            final title = (doc.data() as Map<String, dynamic>)['title']?.toString().toLowerCase() ?? '';
                            return title.contains(query);
                          }).toList();

                          return ListView.builder(
                            controller: scrollController,
                            itemCount: docs.length,
                            itemBuilder: (context, index) {
                              final doc = docs[index];
                              final movie = doc.data() as Map<String, dynamic>;
                              final isSelected = _selectedMovieIds.contains(doc.id);

                              return ListTile(
                                leading: Image.network(movie['img'] ?? '', width: 40, height: 60, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 40, height: 60, color: Colors.grey)),
                                title: Text(movie['title'] ?? 'Unknown', style: const TextStyle(color: Colors.white)),
                                subtitle: Text(movie['year'] ?? '', style: const TextStyle(color: Colors.grey)),
                                trailing: Icon(
                                  isSelected ? Icons.check_circle : Icons.add_circle_outline,
                                  color: isSelected ? const Color(0xFFF28C00) : Colors.grey,
                                ),
                                onTap: () {
                                  // Toggles the selection state of the movie
                                  setState(() {
                                    if (isSelected) {
                                      _selectedMovieIds.remove(doc.id);
                                      _selectedMoviesData.removeWhere((m) => m['id'] == doc.id);
                                    } else {
                                      _selectedMovieIds.add(doc.id);
                                      movie['id'] = doc.id;
                                      _selectedMoviesData.add(movie);
                                    }
                                  });
                                  // Refreshes the modal sheet's UI
                                  setModalState(() {});
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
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
        title: Text(widget.listId == null ? 'CREATE RECOMMENDED LIST' : 'EDIT LIST',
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
              // Basic List Info Fields
              _buildTextField(_titleController, 'List Title (e.g., Sci-Fi Masterpieces)', Icons.folder),
              _buildTextField(_imgController, 'Cover Image URL', Icons.image),
              
              const SizedBox(height: 20),
              // Section for adding/removing movies from the list
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Movies in this list', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: _showMoviePicker,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Movies'),
                    style: TextButton.styleFrom(foregroundColor: const Color(0xFFF28C00)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Shows a placeholder if the list is empty
              if (_selectedMoviesData.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Text('No movies added yet.', style: TextStyle(color: Colors.grey)),
                  ),
                )
              else
                // List of currently selected movies with remove options
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _selectedMoviesData.length,
                  itemBuilder: (context, index) {
                    final movie = _selectedMoviesData[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Image.network(movie['img'] ?? '', width: 30, height: 45, fit: BoxFit.cover),
                      title: Text(movie['title'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 14)),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 20),
                        onPressed: () {
                          // Removes the movie from the current selection
                          setState(() {
                            _selectedMovieIds.remove(movie['id']);
                            _selectedMoviesData.removeAt(index);
                          });
                        },
                      ),
                    );
                  },
                ),

              const SizedBox(height: 40),
              // Submit button with loading state
              _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFFF28C00)))
                  : ElevatedButton(
                      onPressed: _saveList,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF28C00),
                        foregroundColor: Colors.black,
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(widget.listId == null ? 'CREATE LIST' : 'UPDATE LIST',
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
  Creates a styled TextField for the admin form.

  Used In:
  Called inside the build method for title and image inputs.

  Parameters:
  TextEditingController controller - Controller for the field.
  String label - Label text to display.
  IconData icon - Prefix icon to show.

  Returns:
  A Widget containing the styled TextFormField.
  */
  Widget _buildTextField(TextEditingController controller, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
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
//------------------ END ADMIN ADD LIST SCREEN CLASS ------------------
