//------------------ IMPORTS ------------------
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/add_reviews_screen.dart';
import 'screens/activity_screen.dart';
import 'screens/profile_screen.dart';
import 'firebase_options.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
//------------------ END IMPORTS ------------------

//------------------ MAIN FUNCTION ------------------
/*
Purpose:
Entry point of the Flutter application.

Used In:
The system calls this function to start the app.

Parameters:
None

Returns:
void
*/
void main() async {
  // Ensures that widget binding is initialized before using any Flutter services
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  
  // Preserves the splash screen while initializing Firebase
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  try {
    // Initializes Firebase with the default options for the current platform
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    // Logs any errors that occur during Firebase initialization
    debugPrint('Firebase initialization error: $e');
  }

  // Runs the main application widget
  runApp(const CineTrackApp());
  
  // Removes the splash screen once the app is ready
  FlutterNativeSplash.remove();
}
//------------------ END MAIN FUNCTION ------------------

//------------------ APP CLASS ------------------
/*
Purpose:
The root widget of the CineTrack application.

Used In:
Called by the main() function to start the UI.

Parameters:
None

Returns:
A MaterialApp widget.
*/
class CineTrackApp extends StatelessWidget {
  const CineTrackApp({super.key});

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CineTrack',
      debugShowCheckedModeBanner: false,
      // Defines the overall look and feel of the application
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF08090A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFF28C00), // Brand Orange
          secondary: Color(0xFFD81B60), // Brand Pink
          surface: Color(0xFF14171A),
          tertiary: Color(0xFF40C4FF), // Brand Cyan
        ),
        useMaterial3: true,
      ),
      // StreamBuilder listens to authentication state changes
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          // Shows a loading indicator while checking auth status
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          // If the user is logged in, navigate to MainNavigation
          if (snapshot.hasData) {
            return const MainNavigation();
          }
          // If the user is not logged in, show the LoginScreen
          return const LoginScreen();
        },
      ),
      // Named routes for navigating within the app
      routes: {
        '/home': (context) => const MainNavigation(),
        '/login': (context) => const LoginScreen(),
      },
    );
  }
}
//------------------ END APP CLASS ------------------

//------------------ MAIN NAVIGATION CLASS ------------------
/*
Purpose:
Handles the main navigation and bottom navigation bar of the app.

Used In:
Set as the home screen when a user is authenticated.

Parameters:
None

Returns:
A Scaffold widget with a BottomNavigationBar.
*/
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  //------------------ STATE VARIABLES ------------------
  // Tracks the currently selected index in the bottom navigation bar
  int _selectedIndex = 0;
  //------------------ END STATE VARIABLES ------------------

  //------------------ BUILD METHOD ------------------
  @override
  Widget build(BuildContext context) {
    // List of pages to display for each navigation item
    final List<Widget> pages = [
      const HomeScreen(),
      const SearchScreen(),
      const AddReviewsScreen(),
      const ActivityScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      // Displays the page corresponding to the selected index
      body: pages[_selectedIndex],
      // Custom Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF08090A),
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05), width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            // Updates the state to reflect the new selected index
            setState(() {
              _selectedIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          selectedItemColor: const Color(0xFFF28C00),
          unselectedItemColor: Colors.grey.withOpacity(0.6),
          showSelectedLabels: false,
          showUnselectedLabels: false,
          elevation: 0,
          items: [
            // Home Navigation Item
            const BottomNavigationBarItem(icon: Icon(Icons.home_filled), label: 'Home'),
            // Search Navigation Item
            const BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
            // Add (Plus) Navigation Item with custom styling
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFD81B60), Color(0xFFF28C00)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 24),
              ),
              label: 'Add',
            ),
            // Activity Navigation Item
            const BottomNavigationBarItem(icon: Icon(Icons.bolt_rounded), label: 'Activity'),
            // Profile Navigation Item
            const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
//------------------ END MAIN NAVIGATION CLASS ------------------
