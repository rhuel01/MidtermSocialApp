//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
//------------------ END IMPORTS ------------------

//------------------ TRAILERS SCREEN CLASS ------------------
/*
Purpose:
Displays a list of movie trailers that users can watch. 
It shows a preview image, title, and duration for each trailer.

Used In:
Intended to be used as a standalone screen for browsing trailers.

Parameters:
None

Returns:
A StatelessWidget that renders the trailers list.
*/
class TrailersScreen extends StatelessWidget {
  const TrailersScreen({super.key});

  //------------------ VARIABLES ------------------
  // Hardcoded list of trailer data for the placeholder UI
  final List<Map<String, String>> trailers = const [
    {'title': 'SINNERS', 'year': '2025', 'duration': '2:15', 'asset': 'assets/trailers/sinners.mp4', 'img': 'https://m.media-amazon.com/images/M/MV5BNzlkM2VjNDctZDRjYS00ZDMyLThhYzAtZTI1NjlkZGY5ZTViXkEyXkFqcGc@._V1_.jpg'},
    {'title': 'WEAPONS', 'year': '2026', 'duration': '1:58', 'asset': 'assets/trailers/weapons.mp4', 'img': 'https://m.media-amazon.com/images/M/MV5BZDUxY2Y5Y2MtZGQ3YS00ZDU4LWIxNzQtNTc3NmY0OTY3YmYxXkEyXkFqcGc@._V1_.jpg'},
    {'title': 'BRING HER BACK', 'year': '2025', 'duration': '2:30', 'asset': 'assets/trailers/bring her back.mp4', 'img': 'https://m.media-amazon.com/images/M/MV5BMjMxNjY2MDU1OV5BMl5BanBnXkFtZTcwOTY5OTY2NQ@@._V1_.jpg'},
    {'title': 'UNTIL DAWN', 'year': '2025', 'duration': '2:05', 'asset': 'assets/trailers/sinners.mp4', 'img': 'https://m.media-amazon.com/images/M/MV5BMGUyM2ZiOTctY2E3Yy00ZGQ0LWIxZGEtNzk4Y2E4YjdiNGEzXkEyXkFqcGc@._V1_.jpg'},
  ];
  //------------------ END VARIABLES ------------------

  //------------------ BUILD METHOD ------------------
  /*
  Purpose:
  Builds the main UI for the Trailers Screen.
  
  Used In:
  Internal Flutter lifecycle method.
  
  Parameters:
  BuildContext context - The build context.
  
  Returns:
  A Scaffold widget containing a scrollable list of trailers.
  */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('TRAILERS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
        backgroundColor: Colors.transparent,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: trailers.length,
        itemBuilder: (context, index) {
          final trailer = trailers[index];
          return GestureDetector(
            onTap: () {
              // Navigates to the VideoPlayerScreen when a trailer card is tapped
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => VideoPlayerScreen(assetPath: trailer['asset']!, title: trailer['title']!),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 20),
              height: 220,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                image: DecorationImage(
                  image: NetworkImage(trailer['img']!),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                  ),
                ),
                child: Stack(
                  children: [
                    // Play Icon Overlay
                    Center(
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: const Color(0xFFF28C00).withOpacity(0.8),
                        child: const Icon(Icons.play_arrow_rounded, color: Colors.black, size: 40),
                      ),
                    ),
                    // Trailer Info (Title, Year, Duration)
                    Positioned(
                      bottom: 16,
                      left: 16,
                      right: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            trailer['title']!,
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.white),
                          ),
                          Text('${trailer['year']} • ${trailer['duration']}', 
                            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
//------------------ END TRAILERS SCREEN CLASS ------------------

//------------------ VIDEO PLAYER SCREEN CLASS ------------------
/*
Purpose:
A dedicated screen that plays a selected local video asset.

Used In:
Called from TrailersScreen when a trailer is selected.

Parameters:
String assetPath - The path to the video asset.
String title - The title of the movie.

Returns:
A StatefulWidget that renders the video player UI.
*/
class VideoPlayerScreen extends StatefulWidget {
  final String assetPath;
  final String title;

  const VideoPlayerScreen({super.key, required this.assetPath, required this.title});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  //------------------ CONTROLLERS ------------------
  // Controller for the underlying video player engine
  late VideoPlayerController _controller;
  //------------------ END CONTROLLERS ------------------

  //------------------ FUNCTIONS ------------------
  /*
  Purpose:
  Initializes the video player controller and starts playback.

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
    _controller = VideoPlayerController.asset(widget.assetPath)
      ..initialize().then((_) {
        // Refreshes the UI once initialization is complete
        setState(() {});
        _controller.play();
      });
  }

  /*
  Purpose:
  Disposes of the video player controller when the screen is closed.

  Used In:
  Internal Flutter lifecycle method.

  Parameters:
  None

  Returns:
  void
  */
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  //------------------ END FUNCTIONS ------------------

  //------------------ BUILD METHOD ------------------
  /*
  Purpose:
  Builds the video player UI with controls.
  
  Used In:
  Internal Flutter lifecycle method.
  
  Parameters:
  BuildContext context - The build context.
  
  Returns:
  A Scaffold widget with the video player.
  */
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.black,
      ),
      body: Center(
        child: _controller.value.isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    // The video surface
                    VideoPlayer(_controller),
                    // Scrubber and progress indicator
                    VideoProgressIndicator(_controller, allowScrubbing: true),
                    // Tap to Play/Pause logic
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _controller.value.isPlaying ? _controller.pause() : _controller.play();
                        });
                      },
                      child: Center(
                        child: _controller.value.isPlaying
                            ? const SizedBox.shrink()
                            : const Icon(Icons.play_circle_fill, size: 80, color: Colors.white54),
                      ),
                    ),
                  ],
                ),
              )
            // Shows a loading indicator while the video initializes
            : const CircularProgressIndicator(color: Color(0xFFF28C00)),
      ),
    );
  }
}
//------------------ END VIDEO PLAYER SCREEN CLASS ------------------
