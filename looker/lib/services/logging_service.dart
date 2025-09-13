

import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Singleton service class for handling all application logging
/// 
/// Uses the singleton pattern to ensure consistent logging state
/// across the entire application lifecycle
class LoggingService {
  // Singleton pattern implementation
  static final LoggingService _instance = LoggingService._internal();
  factory LoggingService() => _instance;
  LoggingService._internal();

  // Static variables to store user and device context
  static String? _userId; // Unique identifier for the current user
  static String? _userName; // Display name of the current user
  static String? _deviceInfo; // Device model and OS information for debugging
  static String? _appVersion; // Current app version for compatibility tracking

  /// Initialize the logging service with user information and device context
  /// 
  /// This method should be called during app startup to:
  /// - Set up user identification for personalized logging
  /// - Gather device information for debugging and compatibility
  /// - Initialize app version tracking for update monitoring
  /// 
  /// @param userId Optional unique identifier for the user
  /// @param userName Optional display name for the user
  static Future<void> initialize({String? userId, String? userName}) async {
    _userId = userId;
    _userName = userName;
    
    // Collect device information for debugging and support purposes
    // This helps identify device-specific issues and compatibility problems
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        _deviceInfo = '${androidInfo.brand} ${androidInfo.model} (Android ${androidInfo.version.release})';
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        _deviceInfo = '${iosInfo.name} ${iosInfo.model} (iOS ${iosInfo.systemVersion})';
      } else {
        _deviceInfo = 'Unknown Device';
      }
    } catch (e) {
      _deviceInfo = 'Device Info Error: $e';
    }

    // Gather app version information for update tracking and compatibility
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
    } catch (e) {
      _appVersion = 'Unknown Version';
    }
  }

  /// Log user actions such as button clicks, menu selections, and interactions
  /// 
  /// This method tracks user behavior patterns to improve UX and accessibility.
  /// Examples: login attempts, search queries, navigation requests, feature usage
  /// 
  /// @param action The type of action performed (e.g., 'login', 'search', 'navigate')
  /// @param message Human-readable description of the action
  /// @param metadata Optional additional data related to the action
  /// @param screen Optional screen name where the action occurred
  static Future<void> logUserAction({
    required String action,
    required String message,
    Map<String, dynamic>? metadata,
    String? screen,
  }) async {
    await _sendLog(
      action: action,
      message: message,
      logType: 'user_action',
      metadata: metadata,
      screen: screen,
    );
  }

  /// Log system events including crashes, errors, and app state changes
  /// 
  /// Critical for monitoring app stability and identifying technical issues.
  /// Helps with debugging crashes and performance problems.
  /// 
  /// @param event The type of system event (e.g., 'app_crash', 'memory_warning')
  /// @param message Description of what happened
  /// @param errorDetails Optional detailed error information
  /// @param stackTrace Optional stack trace for debugging
  /// @param metadata Optional additional context data
  static Future<void> logSystemEvent({
    required String event,
    required String message,
    String? errorDetails,
    String? stackTrace,
    Map<String, dynamic>? metadata,
  }) async {
    final logMetadata = <String, dynamic>{
      ...?metadata,
      if (errorDetails != null) 'error_details': errorDetails,
      if (stackTrace != null) 'stack_trace': stackTrace,
    };

    await _sendLog(
      action: event,
      message: message,
      logType: 'system_event',
      metadata: logMetadata,
    );
  }

  /// Log navigation events to track user journey and app flow
  /// 
  /// Essential for understanding how users move through the app,
  /// identifying navigation pain points, and optimizing user experience.
  /// 
  /// @param from Screen or section the user is navigating from
  /// @param to Screen or section the user is navigating to
  /// @param destination Optional specific destination (e.g., address, place name)
  /// @param routeData Optional additional routing information
  static Future<void> logNavigation({
    required String from,
    required String to,
    String? destination,
    Map<String, dynamic>? routeData,
  }) async {
    final metadata = <String, dynamic>{
      'from_screen': from,
      'to_screen': to,
      if (destination != null) 'destination': destination,
      ...?routeData,
    };

    await _sendLog(
      action: 'navigation',
      message: 'User navigated from $from to $to',
      logType: 'navigation',
      metadata: metadata,
    );
  }

  /// Log search activities to understand user intent and improve search functionality
  /// 
  /// Tracks what users are looking for, search success rates, and popular queries.
  /// Helps improve search algorithms and location database coverage.
  /// 
  /// @param query The search term or phrase entered by the user
  /// @param resultCount Number of results returned (null if unknown)
  /// @param location Optional user location context for the search
  /// @param successful Whether the search yielded useful results
  static Future<void> logSearch({
    required String query,
    int? resultCount,
    String? location,
    bool? successful,
  }) async {
    final metadata = <String, dynamic>{
      'search_query': query,
      if (resultCount != null) 'result_count': resultCount,
      if (location != null) 'user_location': location,
      'successful': successful ?? false,
    };

    await _sendLog(
      action: 'search',
      message: 'User searched for: $query',
      logType: 'search',
      metadata: metadata,
    );
  }

  /// Log authentication events for security monitoring and user experience
  /// 
  /// Tracks login/logout activities, authentication methods used,
  /// and security-related events while maintaining user privacy.
  /// 
  /// @param authType Type of authentication action ('login', 'registration', 'logout')
  /// @param successful Whether the authentication was successful
  /// @param errorMessage Optional error description for failed attempts
  /// @param authMethod Method used ('face_recognition', 'manual', 'biometric')
  static Future<void> logAuth({
    required String authType, // 'login', 'registration', 'logout'
    required bool successful,
    String? errorMessage,
    String? authMethod, // 'face_recognition', 'manual', 'biometric'
  }) async {
    final metadata = <String, dynamic>{
      'auth_type': authType,
      'successful': successful,
      'auth_method': authMethod ?? 'manual',
      if (errorMessage != null) 'error_message': errorMessage,
    };

    await _sendLog(
      action: authType,
      message: successful 
        ? '$authType successful for user ${_userName ?? "unknown"}'
        : '$authType failed: ${errorMessage ?? "unknown error"}',
      logType: 'authentication',
      metadata: metadata,
    );
  }

  /// Log app lifecycle events for monitoring app stability and usage patterns
  /// 
  /// Tracks when the app starts, resumes, pauses, or crashes.
  /// Essential for understanding app performance and user engagement.
  /// 
  /// @param event Lifecycle event type ('app_start', 'app_resume', 'app_pause', 'app_crash')
  /// @param additionalInfo Optional context about the lifecycle event
  static Future<void> logAppLifecycle({
    required String event, // 'app_start', 'app_resume', 'app_pause', 'app_crash'
    String? additionalInfo,
  }) async {
    await _sendLog(
      action: event,
      message: 'App lifecycle event: $event',
      logType: 'app_lifecycle',
      metadata: {
        'event_type': event,
        if (additionalInfo != null) 'additional_info': additionalInfo,
        'app_version': _appVersion ?? 'unknown',
        'device_info': _deviceInfo ?? 'unknown',
      },
    );
  }

  /// Log location updates with privacy considerations
  /// 
  /// Tracks location changes for navigation and accessibility features.
  /// Location data is used to improve routing and provide location-based services.
  /// All location logging respects user privacy settings and permissions.
  /// 
  /// @param latitude GPS latitude coordinate
  /// @param longitude GPS longitude coordinate  
  /// @param address Optional human-readable address
  /// @param accuracy Optional GPS accuracy in meters
  /// @param source Location source ('gps', 'network', 'manual')
  /// @param context Context for location update ('navigation', 'search', 'automatic')
  static Future<void> logLocation({
    required double latitude,
    required double longitude,
    String? address,
    double? accuracy,
    String? source, // 'gps', 'network', 'manual'
    String? context, // 'navigation', 'search', 'automatic'
  }) async {
    await _sendLog(
      action: 'location_update',
      message: 'Location updated for user ${_userName ?? "unknown"}',
      logType: 'location',
      metadata: {
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
        'accuracy': accuracy,
        'source': source ?? 'unknown',
        'context': context ?? 'automatic',
        'coordinates': '$latitude,$longitude',
      },
    );
  }

  /// Log usage of specific accessibility and navigation features
  /// 
  /// Tracks which features users find most valuable, helping prioritize
  /// development efforts and improve accessibility offerings.
  /// 
  /// @param feature Feature name ('obstacle_detection', 'voice_commands', 'face_recognition')
  /// @param action Optional specific action within the feature
  /// @param featureData Optional additional data about feature usage
  static Future<void> logFeatureUsage({
    required String feature, // 'obstacle_detection', 'voice_commands', 'face_recognition'
    String? action,
    Map<String, dynamic>? featureData,
  }) async {
    await _sendLog(
      action: 'feature_usage',
      message: 'User used feature: $feature',
      logType: 'feature_usage',
      metadata: {
        'feature_name': feature,
        'feature_action': action,
        ...?featureData,
      },
    );
  }

  /// Private method to send logs to backend service
  /// 
  /// Handles the actual transmission of log data to the backend server.
  /// Includes error handling to prevent logging failures from affecting app performance.
  /// Uses environment variables for backend configuration.
  /// 
  /// @param action The action type being logged
  /// @param message Human-readable log message
  /// @param logType Category of log for backend processing
  /// @param metadata Optional additional structured data
  /// @param screen Optional screen context information
  static Future<void> _sendLog({
    required String action,
    required String message,
    required String logType,
    Map<String, dynamic>? metadata,
    String? screen,
  }) async {
    try {
      // Retrieve backend configuration from environment variables
      final backendIp = dotenv.env['BACKEND_IP'];
      final backendPort = dotenv.env['BACKEND_PORT'];
      
      if (backendIp == null || backendPort == null) {
        print('Logging Service: Backend configuration not found');
        return;
      }

      final url = Uri.parse('http://$backendIp:$backendPort/logs/mobile');

      // Construct comprehensive log payload with all available context
      final logData = {
        'action': action,
        'message': message,
        'log_type': logType,
        'timestamp': DateTime.now().toIso8601String(),
        'user_id': _userId,
        'user_name': _userName,
        'device_info': _deviceInfo,
        'app_version': _appVersion,
        'screen': screen,
        'metadata': metadata ?? {},
      };

      // Send log data with timeout to prevent hanging
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode(logData),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) {
        print('Logging Service: Failed to send log - ${response.statusCode}');
      }
    } catch (e) {
      // Silently fail to prevent logging errors from crashing the app
      // This ensures that logging issues don't impact user experience
      print('Logging Service Error: $e');
    }
  }

  /// Log unhandled errors and crashes for debugging and stability monitoring
  /// 
  /// Critical for identifying and fixing app crashes, performance issues,
  /// and unexpected behaviors. Helps maintain app stability and user experience.
  /// 
  /// @param error Description of the error that occurred
  /// @param stackTrace Optional stack trace for debugging
  /// @param context Optional context where the error occurred
  /// @param additionalData Optional extra data related to the error
  static Future<void> logError({
    required String error,
    String? stackTrace,
    String? context,
    Map<String, dynamic>? additionalData,
  }) async {
    await logSystemEvent(
      event: 'app_error',
      message: 'Unhandled error: $error',
      errorDetails: error,
      stackTrace: stackTrace,
      metadata: {
        'error_context': context ?? 'unknown',
        ...?additionalData,
      },
    );
  }

  /// Update user information when user logs in
  /// 
  /// Called after successful authentication to associate subsequent logs
  /// with the authenticated user for personalized analytics and support.
  static void updateUserInfo({required String userId, required String userName}) {
    _userId = userId;
    _userName = userName;
  }

  /// Clear user information when user logs out
  /// 
  /// Ensures user privacy by removing personal identifiers from logs
  /// after the user logs out of the application.
  static void clearUserInfo() {
    _userId = null;
    _userName = null;
  }
}

/// Extension methods for easy logging from any widget or class
/// 
/// Provides convenient logging methods that can be called from any object,
/// automatically including the class name as context for easier debugging.
/// 
/// Usage example:
/// ```dart
/// class MyWidget extends StatelessWidget {
///   void onButtonPressed() {
///     logUserAction('button_press', 'User pressed save button');
///   }
/// }
/// ```
extension LoggingExtension on Object {
  /// Log a user action with automatic screen context
  /// 
  /// @param action Type of action performed
  /// @param message Description of the action
  /// @param metadata Optional additional data
  void logUserAction(String action, String message, {Map<String, dynamic>? metadata}) {
    LoggingService.logUserAction(
      action: action,
      message: message,
      metadata: metadata,
      screen: runtimeType.toString(), // Automatically includes the class name
    );
  }

  /// Log an error with automatic context
  /// 
  /// @param error Error description
  /// @param stackTrace Optional stack trace
  /// @param metadata Optional additional error data
  void logError(String error, {String? stackTrace, Map<String, dynamic>? metadata}) {
    LoggingService.logError(
      error: error,
      stackTrace: stackTrace,
      context: runtimeType.toString(), // Automatically includes the class name
      additionalData: metadata,
    );
  }
}
