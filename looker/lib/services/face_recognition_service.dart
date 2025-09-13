

import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Singleton service for handling face recognition authentication
/// 
/// Manages all facial recognition operations including user registration
/// and authentication using backend machine learning services.
class FaceRecognitionService {
  // Singleton pattern for consistent service access
  static final FaceRecognitionService _instance = FaceRecognitionService._internal();
  factory FaceRecognitionService() => _instance;
  FaceRecognitionService._internal();

  /// Constructs the backend service URL from environment configuration
  /// 
  /// Uses environment variables for flexible deployment across different
  /// environments (development, staging, production)
  String get _baseUrl {
    final backendIp = dotenv.env['BACKEND_IP'];
    final backendPort = dotenv.env['BACKEND_PORT'];
    return 'http://$backendIp:$backendPort';
  }

  /// Converts image file to base64 string for secure transmission
  /// 
  /// Encodes the facial image data for safe transmission over HTTP.
  /// Base64 encoding ensures binary image data can be included in JSON payloads.
  /// 
  /// @param imageFile The image file containing the user's face
  /// @return Base64 encoded string representation of the image
  String _imageToBase64(File imageFile) {
    final bytes = imageFile.readAsBytesSync();
    return base64Encode(bytes);
  }

  /// Register a new user with facial biometric data
  /// 
  /// Creates a new user account with optional facial recognition enrollment.
  /// The face image is processed by backend ML services to create a biometric
  /// template for future authentication while maintaining user privacy.
  /// 
  /// @param name Full name of the user for account creation
  /// @param mobileNumber Phone number for account identification and recovery
  /// @param faceImage Optional facial image for biometric enrollment
  /// @return Map containing success status, response data, and HTTP status code
  Future<Map<String, dynamic>> registerWithFace({
    required String name,
    required String mobileNumber,
    File? faceImage,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/register');
      
      // Prepare user registration data
      Map<String, dynamic> requestBody = {
        'name': name,
        'mobile_number': mobileNumber,
      };
      
      // Include facial biometric data if provided
      if (faceImage != null) {
        final base64Image = _imageToBase64(faceImage);
        requestBody['face_image'] = 'data:image/jpeg;base64,$base64Image';
      }
      
      // Send registration request to backend service
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
      
      // Return structured response for caller handling
      return {
        'success': response.statusCode == 200,
        'data': jsonDecode(response.body),
        'statusCode': response.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> loginWithFace({
    File? faceImage,
    String? name,
    String? mobileNumber,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/login');
      
      Map<String, dynamic> requestBody = {};
      
      if (faceImage != null) {
        final base64Image = _imageToBase64(faceImage);
        requestBody['face_image'] = 'data:image/jpeg;base64,$base64Image';
      }
      
      if (name != null && mobileNumber != null) {
        requestBody['name'] = name;
        requestBody['mobile_number'] = mobileNumber;
      }
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
      
      return {
        'success': response.statusCode == 200,
        'data': jsonDecode(response.body),
        'statusCode': response.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> verifyFace(File faceImage) async {
    try {
      final url = Uri.parse('$_baseUrl/verify_face');
      final base64Image = _imageToBase64(faceImage);
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'face_image': 'data:image/jpeg;base64,$base64Image',
        }),
      );
      
      return {
        'success': response.statusCode == 200,
        'data': jsonDecode(response.body),
        'statusCode': response.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> checkFaceRegistered({
    required String name,
    required String mobileNumber,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/check_face_registered');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'mobile_number': mobileNumber,
        }),
      );
      
      return {
        'success': response.statusCode == 200,
        'data': jsonDecode(response.body),
        'statusCode': response.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  Future<Map<String, dynamic>> updateFace({
    required String name,
    required String mobileNumber,
    required File faceImage,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/update_face');
      final base64Image = _imageToBase64(faceImage);
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'mobile_number': mobileNumber,
          'face_image': 'data:image/jpeg;base64,$base64Image',
        }),
      );
      
      return {
        'success': response.statusCode == 200,
        'data': jsonDecode(response.body),
        'statusCode': response.statusCode,
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }
} 