

import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'screens/navigation_screen.dart';
import 'screens/search_screen.dart';
import 'screens/sdk_navigate.dart';
import 'screens/obstacle_detection_screen.dart';
import 'screens/login_screen.dart';
import 'screens/registration_screen.dart';
import 'screens/place_widget.dart';
import 'screens/test_logging_screen.dart';
import 'package:google_fonts/google_fonts.dart';

/// Main application widget that configures app-wide settings
/// 
/// This widget sets up:
/// - Material Design 3 theme with accessibility-friendly colors
/// - Navigation routing for all app screens
/// - Global typography using Poppins font for better readability
/// - Consistent UI components styling (buttons, cards, inputs)
class LookerApp extends StatelessWidget {
  const LookerApp({super.key});

  /// Builds the MaterialApp with custom theme and routing configuration
  /// 
  /// The theme prioritizes accessibility with:
  /// - High contrast colors (dark gray #333333 on white backgrounds)
  /// - Large touch targets and readable font sizes
  /// - Consistent spacing and visual hierarchy
  /// - Rounded corners for better visual appeal and accessibility
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looker',
      debugShowCheckedModeBanner: false,
      
      // Theme configuration optimized for accessibility and visual appeal
      theme: ThemeData(
        // Material Design 3 color scheme with white as primary seed color
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.white,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.white,
        
        // App bar styling with consistent branding and accessibility
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF333333), // Dark gray for high contrast
          elevation: 1, // Subtle shadow for depth
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 26, // Large size for accessibility
            color: Color(0xFF333333),
            letterSpacing: 0.5, // Improved readability
          ),
          iconTheme: IconThemeData(color: Color(0xFF333333)),
        ),
        
        // Elevated button styling for primary actions
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF333333), // Dark background
            foregroundColor: Colors.white, // White text for contrast
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22), // Rounded for accessibility
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            padding: const EdgeInsets.symmetric(vertical: 18), // Large touch target
            elevation: 2,
            shadowColor: Colors.grey.shade300,
          ),
        ),
        
        // Input field styling for forms and search functionality
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade50, // Light background for input fields
          contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFF333333), width: 2), // Thick border for focus
          ),
          labelStyle: const TextStyle(color: Color(0xFF666666)),
          prefixIconColor: Color(0xFF666666),
        ),
        
        // Card styling for content containers and information display
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 2, // Subtle shadow for depth
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(28)), // Highly rounded corners
            side: BorderSide(color: Colors.grey.shade200), // Subtle border
          ),
          shadowColor: Colors.grey.shade300,
        ),
        
        // Icon theme for consistent iconography throughout the app
        iconTheme: const IconThemeData(color: Color(0xFF333333), size: 28), // Large icons for accessibility
        
        // Typography theme using Poppins font for better readability
        textTheme: GoogleFonts.poppinsTextTheme().copyWith(
          headlineLarge: GoogleFonts.poppins(fontSize: 38, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
          headlineMedium: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
          titleLarge: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF333333)),
          bodyLarge: GoogleFonts.poppins(fontSize: 18, color: Color(0xFF555555)), // Slightly lighter for body text
          bodyMedium: GoogleFonts.poppins(fontSize: 16, color: Color(0xFF555555)),
        ),
      ),
      
        // Application routing configuration
        initialRoute: '/login', // Start with login screen for user authentication
        // Custom route generator for handling navigation between screens
        onGenerateRoute: (settings) {
          switch (settings.name) {
            // Authentication routes
            case '/login':
              return MaterialPageRoute(builder: (_) => const LoginScreen());
            case '/register':
              return MaterialPageRoute(builder: (_) => const RegistrationScreen());
            
            // Main app routes
            case '/':
              return MaterialPageRoute(
                builder: (_) => const WelcomeScreen(), // Home/welcome screen
                settings: settings,
              );
            case '/navigation':
              return MaterialPageRoute(
                builder: (_) => const NavigationScreen(), // Core navigation functionality
                settings: settings,
              );
            case '/search':
              return MaterialPageRoute(
                builder: (_) => const SearchScreen(), // Location search and discovery
                settings: settings,
              );
            case '/navigate':
              return MaterialPageRoute(
                builder: (_) => const NavigationSDKScreen(), // Advanced navigation with SDK
                settings: settings,
              );
            
            // Feature-specific routes
            case '/obstacle_detection':
              return MaterialPageRoute(builder: (_) => const ObstacleDetectionScreen()); // Accessibility feature
            case '/my_places':
              return MaterialPageRoute(builder: (_) => const PlaceWidget()); // Saved places management
            
            // Development and testing routes
            case '/test_logging':
              return MaterialPageRoute(builder: (_) => const TestLoggingScreen()); // Logging system testing
            
            // Fallback for unknown routes
            default:
              return MaterialPageRoute(
                builder: (_) => Scaffold(
                  body: Center(child: Text('Unknown route: ${settings.name}')),
                ),
              );
          }
        },
      );
  }
}
