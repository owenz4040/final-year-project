// Main entry point for the Looker mobile application

import 'package:flutter/material.dart';
import 'dart:ui';
import 'app.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/logging_service.dart';

/// Main entry point of the application
/// Set up global error handling, logging, and initializes the app
void main() async {
  // Ensure Flutter binding is initialized before any async operations
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load environment variables from .env file for configuration
  await dotenv.load(fileName: ".env");
  
  // Initialize the centralized logging service for error tracking and analytics
  await LoggingService.initialize();
  
  // Set up global error handling for Flutter framework errors
  // This catches errors in widgets, rendering, and Flutter-specific operations
  FlutterError.onError = (FlutterErrorDetails details) {
    LoggingService.logError(
      error: details.exception.toString(),
      stackTrace: details.stack.toString(),
      context: 'Flutter Framework Error',
    );
    
    // Also print to console for debugging during development
    FlutterError.presentError(details);
  };
  
  // Handle errors outside of Flutter framework (platform-specific errors)
  // This catches Dart runtime errors and platform channel errors
  PlatformDispatcher.instance.onError = (error, stack) {
    LoggingService.logError(
      error: error.toString(),
      stackTrace: stack.toString(),
      context: 'Platform Error',
    );
    return true; // Indicates the error was handled
  };
  
  // Log successful application startup for monitoring and analytics
  LoggingService.logAppLifecycle(
    event: 'app_start',
    additionalInfo: 'Application launched successfully',
  );
  
  // Launch the main Looker application widget
  runApp(const LookerApp());
}