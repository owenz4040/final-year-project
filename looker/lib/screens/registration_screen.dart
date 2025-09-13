
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'login_screen.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/logging_service.dart';
import 'dart:ui';

/// Stateful widget for new user registration with accessibility features
/// 
/// Provides a simplified registration process optimized for accessibility
/// with multiple input methods and clear user feedback.
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({Key? key}) : super(key: key);

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

/// State management for registration screen with voice input capabilities
class _RegistrationScreenState extends State<RegistrationScreen> {
  // Text input controllers for user registration data
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  
  // Speech recognition system for accessibility
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  // State tracking variables
  bool _isListening = false; // Voice input active state
  String _currentField = ''; // Currently active field for voice input
  bool _isLoading = false; // Registration processing state
  String? _errorMessage; // Error display for validation or network issues
  bool _isFormValid = false; // Form validation state

  @override
  void initState() {
    super.initState();
    // Stop any ongoing text-to-speech from previous screens
    // Ensures clean audio experience for accessibility users
    Future.microtask(() => FlutterTts().stop());
    
    // Add listeners to text controllers to update form validation
    _nameController.addListener(_updateFormValidation);
    _mobileController.addListener(_updateFormValidation);
  }

  @override
  void dispose() {
    // Clean up controllers and listeners
    _nameController.removeListener(_updateFormValidation);
    _mobileController.removeListener(_updateFormValidation);
    _nameController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  /// Update form validation state when text fields change
  void _updateFormValidation() {
    setState(() {
      _isFormValid = _nameController.text.trim().isNotEmpty && 
                     _mobileController.text.trim().isNotEmpty;
    });
  }

  /// Handle new user registration with validation and backend integration
  /// 
  /// Processes user registration data through backend services while
  /// providing comprehensive validation and error handling for accessibility.
  /// Includes analytics tracking for user onboarding optimization.
  Future<void> _register() async {
    // Update UI to show processing state and clear previous errors
    setState(() { _isLoading = true; _errorMessage = null; });
    
    // Retrieve and validate user input
    final name = _nameController.text.trim();
    final mobile = _mobileController.text.trim();
    
    // Log registration attempt for analytics and user journey tracking
    LoggingService.logUserAction(
      action: 'registration_attempt',
      message: 'User attempting registration',
      metadata: {
        'name_provided': name.isNotEmpty,
        'mobile_provided': mobile.isNotEmpty,
      },
      screen: 'RegistrationScreen',
    );
    
    // Validate required fields before backend submission
    if (name.isEmpty || mobile.isEmpty) {
      LoggingService.logUserAction(
        action: 'registration_validation_failed',
        message: 'Registration failed: Missing credentials',
        screen: 'RegistrationScreen',
      );
      setState(() {
        _isLoading = false;
        _errorMessage = 'Please enter both name and mobile number';
      });
      return;
    }
    
    try {
      final String backendIp = dotenv.env['BACKEND_IP'] ?? '';
      final String backendPort = dotenv.env['BACKEND_PORT'] ?? '';
      final url = Uri.parse('http://$backendIp:$backendPort/register');
      
      // Debug logging to help troubleshoot connectivity
      print('🔗 Attempting registration to: $url');
      
      // Prepare request body
      final Map<String, dynamic> requestBody = {
        'name': name,
        'mobile_number': mobile,
      };
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 10));
      
      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');
      
      if (response.statusCode == 200) {
        // Log successful registration
        LoggingService.logAuth(
          authType: 'registration',
          successful: true,
          authMethod: 'manual',
        );
        
        // Update logging service with user info
        LoggingService.updateUserInfo(
          userId: mobile,
          userName: name,
        );
        
        UserSession.name = name;
        UserSession.mobileNumber = mobile;
        Navigator.pushReplacementNamed(context, '/', arguments: {'playWelcomeAudio': false});
      } else {
        // Try to parse JSON response, fallback to raw body if it fails
        String errorMessage;
        try {
          final responseData = jsonDecode(response.body);
          errorMessage = responseData['message'] ?? response.body;
        } catch (e) {
          // If JSON parsing fails, the server probably returned HTML (like an error page)
          errorMessage = 'Server error (Status ${response.statusCode})';
          print('Failed to parse JSON response: ${response.body}');
        }
        
        // Log failed registration
        LoggingService.logAuth(
          authType: 'registration',
          successful: false,
          errorMessage: errorMessage,
          authMethod: 'manual',
        );
        
        setState(() {
          if (response.statusCode == 404) {
            _errorMessage = 'Server not found. Please check if the backend is running.';
          } else if (response.statusCode == 409) {
            _errorMessage = 'User already exists. Please try logging in instead.';
          } else {
            _errorMessage = 'Registration failed: $errorMessage (Error ${response.statusCode})';
          }
        });
      }
    } on TimeoutException catch (e) {
      // Request timeout
      LoggingService.logAuth(
        authType: 'registration',
        successful: false,
        errorMessage: 'Timeout error: ${e.toString()}',
        authMethod: 'manual',
      );
      
      setState(() {
        _errorMessage = 'Request timed out. The server may be slow or unavailable.';
      });
    } on http.ClientException catch (e) {
      // Network connection issues
      LoggingService.logAuth(
        authType: 'registration',
        successful: false,
        errorMessage: 'Network error: ${e.toString()}',
        authMethod: 'manual',
      );
      
      setState(() {
        _errorMessage = 'Network error: Unable to connect to server. Please check your internet connection and ensure the backend server is running.';
      });
    } catch (e) {
      // Log registration error
      LoggingService.logAuth(
        authType: 'registration',
        successful: false,
        errorMessage: e.toString(),
        authMethod: 'manual',
      );
      
      setState(() {
        _errorMessage = 'Unexpected error: $e';
      });
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  Future<void> _startListening(String field) async {
    if (_isListening) return;
    bool available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (error) {
        setState(() => _isListening = false);
      },
    );
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition not available on this device')),
        );
      }
      return;
    }
    setState(() {
      _isListening = true;
      _currentField = field;
    });
    await _speech.listen(
      onResult: (result) {
        if (result.finalResult) {
          setState(() {
            _isListening = false;
            if (_currentField == 'name') {
              _nameController.text = result.recognizedWords;
            } else if (_currentField == 'mobile') {
              _mobileController.text = result.recognizedWords.replaceAll(RegExp(r'[^0-9]'), '');
            }
          });
        }
      },
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      localeId: 'en_US',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Center(
        child: SingleChildScrollView(
          child: AnimatedOpacity(
            opacity: 1.0,
            duration: const Duration(milliseconds: 800),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 48.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Card(
                    elevation: 16,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
                    child: Padding(
                      padding: const EdgeInsets.all(36.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Create Account',
                              style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 32),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _nameController,
                                  decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.person)),
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.mic, color: _isListening && _currentField == 'name' ? theme.colorScheme.primary : null),
                                onPressed: _isListening ? null : () => _startListening('name'),
                                tooltip: 'Speak Name',
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _mobileController,
                                  decoration: const InputDecoration(labelText: 'Mobile Number', prefixIcon: Icon(Icons.phone)),
                                  keyboardType: TextInputType.phone,
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.mic, color: _isListening && _currentField == 'mobile' ? theme.colorScheme.primary : null),
                                onPressed: _isListening ? null : () => _startListening('mobile'),
                                tooltip: 'Speak Mobile Number',
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          if (_errorMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                            ),
                          SizedBox(
                            width: double.infinity,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFF6A11CB), Color(0xFF2575FC)]),
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.15),
                                    blurRadius: 16,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                  padding: const EdgeInsets.symmetric(vertical: 20),
                                ),
                                onPressed: (_isLoading || !_isFormValid)
                                    ? null
                                    : _register,
                                child: _isLoading
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Text('Register (Name & Mobile Required)'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextButton(
                            onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                            child: const Text('Already have an account? Login'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}