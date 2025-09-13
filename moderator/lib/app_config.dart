// Import environment variable management package
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Application configuration class that manages environment variables and API settings
/// Provides centralized access to configuration values like API keys and server URLs
/// Uses .env file for secure storage of sensitive configuration data
class AppConfig {
  /// Google Maps API key for location services and map functionality
  /// Retrieved from environment variable 'GOOGLE_MAPS_API_KEY'
  /// Returns empty string if not configured to prevent null errors
  static String get googleMapsApiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
  
  /// Backend server base URL constructed from IP and port environment variables
  /// Dynamically builds the complete server URL for API requests
  /// Defaults to localhost:8080 if environment variables are not set
  static String get backendBaseUrl {
    // Get backend server IP address from environment (defaults to localhost)
    final ip = dotenv.env['BACKEND_IP'] ?? 'localhost';
    
    // Get backend server port from environment (defaults to 8080)
    final port = dotenv.env['BACKEND_PORT'] ?? '8080';
    
    // Construct and return complete HTTP URL
    return 'http://$ip:$port';
  }
}
