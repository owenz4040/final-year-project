
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'admin_screen.dart';


void main() async {
  // Ensure Flutter binding is initialized before running async operations
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables from .env file for configuration
  // This allows for secure storage of API keys and configuration values
  try {
    await dotenv.load();
  } catch (e) {
    // Continue without .env file if it doesn't exist
    // This ensures the app can still run in environments without .env files
    print('Warning: Could not load .env file: $e');
  }
  
  // Start the main application widget
  runApp(const ModeratorApp());
}

/// Main application widget that sets up the MaterialApp with custom theming
/// This is the root widget that defines the overall app structure and theme
class ModeratorApp extends StatelessWidget {
  const ModeratorApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looker Moderator',
      theme: ThemeData(
        // Enable Material 3 design system for modern UI components
        useMaterial3: true,
        brightness: Brightness.light,
        // Define custom color scheme with modern gradient colors
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF667EEA), // Modern gradient blue
          brightness: Brightness.light,
          primary: const Color(0xFF667EEA),    // Primary blue color
          secondary: const Color(0xFF764BA2),  // Purple secondary color
          tertiary: const Color(0xFF43E97B),   // Green accent color
          surface: const Color(0xFFFBFBFB),    // Light surface color
          background: const Color(0xFFF8FAFC), // App background color
          surfaceVariant: const Color(0xFFF1F5F9), // Card and container surfaces
          outline: const Color(0xFFE2E8F0),    // Border and divider color
          shadow: const Color(0xFF1E293B).withOpacity(0.1), // Subtle shadow
        ),
        // Custom font family for consistent typography
        fontFamily: 'Inter',
        // Modern app bar theme with transparent background and clean styling
        appBarTheme: AppBarTheme(
          elevation: 0,                        // Remove shadow for clean look
          centerTitle: true,                   // Center the app bar title
          backgroundColor: Colors.transparent, // Transparent background
          foregroundColor: const Color(0xFF1E293B), // Dark text color
          systemOverlayStyle: SystemUiOverlayStyle.dark, // Status bar styling
          titleTextStyle: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,        // Bold font weight for prominence
            color: Color(0xFF1E293B),           // Dark slate color
            letterSpacing: -0.5,                // Tight letter spacing for modern look
          ),
        ),
        // Modern card theme with rounded corners and subtle shadows
        cardTheme: CardThemeData(
          elevation: 0,                         // Remove default elevation
          shadowColor: const Color(0xFF1E293B).withOpacity(0.1), // Subtle shadow
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20), // Rounded corners
          ),
          color: Colors.white,                  // Clean white background
          surfaceTintColor: Colors.transparent, // Remove Material 3 tint
        ),
        // Primary elevated button theme with gradient-inspired styling
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 0,                       // Flat design without shadow
            shadowColor: Colors.transparent,   // No shadow color
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16), // Generous padding
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16), // Rounded corners
            ),
            backgroundColor: const Color(0xFF667EEA), // Primary blue background
            foregroundColor: Colors.white,     // White text/icon color
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,     // Semi-bold font weight
              letterSpacing: 0.5,              // Spaced letters for readability
            ),
          ).copyWith(
            // Subtle white overlay on press for feedback
            overlayColor: MaterialStateProperty.all(
              Colors.white.withOpacity(0.1),
            ),
          ),
        ),
        // Secondary filled button theme with accent green color
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 0,                       // Flat design
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: const Color(0xFF43E97B), // Bright green background
            foregroundColor: const Color(0xFF1E293B), // Dark text for contrast
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        // Outlined button theme with border styling
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            side: const BorderSide(
              color: Color(0xFF667EEA),         // Primary blue border
              width: 2,                        // Visible border width
            ),
            foregroundColor: const Color(0xFF667EEA), // Matching text color
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
        ),
        // Modern input field styling with filled background and borders
        inputDecorationTheme: InputDecorationTheme(
          filled: true,                        // Enable background fill
          fillColor: const Color(0xFFF8FAFC),  // Light gray background
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), // Rounded input fields
            borderSide: const BorderSide(
              color: Color(0xFFE2E8F0),        // Light border color
              width: 1.5,                      // Border thickness
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: Color(0xFFE2E8F0),        // Default border color
              width: 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: Color(0xFF667EEA),        // Primary blue when focused
              width: 2,                        // Thicker border when focused
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18), // Inner spacing
          hintStyle: TextStyle(
            color: const Color(0xFF64748B).withOpacity(0.7), // Subtle hint text
            fontWeight: FontWeight.w500,
          ),
        ),
        // Comprehensive text theme defining typography hierarchy
        // Using modern font weights and spacing for professional appearance
        textTheme: const TextTheme(
          // Large display text for major headings and hero content
          displayLarge: TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w900,        // Extra bold for impact
            letterSpacing: -1.5,                // Tight spacing for large text
            color: Color(0xFF0F172A),           // Deep slate color
            height: 1.1,                        // Tight line height
          ),
          // Medium display text for section headers
          displayMedium: TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.0,
            color: Color(0xFF0F172A),
            height: 1.2,
          ),
          // Headline styles for page titles and major sections
          headlineLarge: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: Color(0xFF1E293B),           // Slate color for hierarchy
            height: 1.2,
          ),
          headlineMedium: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: Color(0xFF1E293B),
            height: 1.3,
          ),
          headlineSmall: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
            color: Color(0xFF334155),           // Lighter slate for smaller headings
            height: 1.3,
          ),
          // Title styles for cards, dialogs, and component headers
          titleLarge: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
            color: Color(0xFF334155),
            height: 1.4,
          ),
          titleMedium: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
            color: Color(0xFF475569),
            height: 1.4,
          ),
          titleSmall: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
            color: Color(0xFF475569),
            height: 1.4,
          ),
          // Body text styles for content and descriptions
          bodyLarge: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
            color: Color(0xFF475569),           // Medium slate for readability
            height: 1.5,                        // Comfortable line height for reading
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
            color: Color(0xFF64748B),           // Lighter slate for secondary text
            height: 1.5,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
            color: Color(0xFF64748B),
            height: 1.5,
          ),
          // Label styles for buttons, form fields, and UI elements
          labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,                 // Wider spacing for labels
            color: Color(0xFF334155),
          ),
          labelMedium: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Color(0xFF475569),
          ),
          labelSmall: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: Color(0xFF64748B),
          ),
        ),
        // Icon theme for consistent icon styling throughout the app
        iconTheme: const IconThemeData(
          color: Color(0xFF667EEA),            // Primary blue for icons
          size: 24,                            // Standard icon size
        ),
        // Divider theme for section separators
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE2E8F0),            // Light gray dividers
          thickness: 1,                        // Thin line thickness
          space: 24,                           // Spacing around dividers
        ),
        // Chip theme for tags and filter elements
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFFF1F5F9), // Light background
          labelStyle: const TextStyle(
            color: Color(0xFF475569),          // Dark text for contrast
            fontWeight: FontWeight.w600,
          ),
          side: BorderSide.none,               // No border for clean look
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), // Rounded chip shape
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // Internal padding
        ),
        // Progress indicator theme for loading states
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Color(0xFF667EEA),            // Primary blue for progress
          linearTrackColor: Color(0xFFE2E8F0), // Light track color
          circularTrackColor: Color(0xFFE2E8F0), // Light circular track
        ),
        // Snack bar theme for notifications and alerts
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF1E293B), // Dark background
          contentTextStyle: const TextStyle(
            color: Colors.white,               // White text for contrast
            fontWeight: FontWeight.w500,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12), // Rounded snack bar
          ),
          behavior: SnackBarBehavior.floating,  // Floating above content
          elevation: 8,                        // Shadow elevation
        ),
      ),
      // Set the home screen to AdminScreen
      home: const AdminScreen(),
      // Remove debug banner in release builds
      debugShowCheckedModeBanner: false,
    );
  }
} 