import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/logging_service.dart';
import 'dart:ui';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _currentField = '';
  bool _isLoading = false;
  String? _errorMessage;
  // Removed unused _localAuth field

  @override
  void initState() {
    super.initState();
    // Defensive: stop any ongoing TTS from previous screens
    Future.microtask(() => FlutterTts().stop());
  }

  Future<void> _login() async {
    setState(() { _isLoading = true; _errorMessage = null; });
    LoggingService.logUserAction(
      action: 'login_attempt',
      message: 'User attempting login',
      metadata: {
        'login_method': 'manual',
        'has_credentials': _nameController.text.isNotEmpty && _mobileController.text.isNotEmpty,
      },
      screen: 'LoginScreen',
    );
    try {
      final backendIp = dotenv.env['BACKEND_IP'];
      final backendPort = dotenv.env['BACKEND_PORT'];
      final url = Uri.parse('http://$backendIp:$backendPort/login');
      
      // Debug logging to help troubleshoot connectivity
      print('🔗 Attempting login to: $url');
      print('📍 Backend IP: $backendIp, Port: $backendPort');
      
      Map<String, dynamic> requestBody = {};
      final name = _nameController.text.trim();
      final mobile = _mobileController.text.trim();
      if (name.isEmpty || mobile.isEmpty) {
        LoggingService.logUserAction(
          action: 'login_validation_failed',
          message: 'Login failed: Missing credentials',
          screen: 'LoginScreen',
        );
        setState(() {
          _isLoading = false;
          _errorMessage = 'Please enter both name and mobile number';
        });
        return;
      }
      requestBody['name'] = name;
      requestBody['mobile_number'] = mobile;
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );
      
      print('📡 Response status: ${response.statusCode}');
      print('📡 Response headers: ${response.headers}');
      print('📡 Response body: ${response.body.length > 200 ? response.body.substring(0, 200) + "..." : response.body}');
      
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        final userData = responseData['user'];
        UserSession.name = userData['name'];
        UserSession.mobileNumber = userData['mobile_number'];
        
        // Update logging service with user info FIRST
        LoggingService.updateUserInfo(
          userId: userData['mobile_number'],
          userName: userData['name'],
        );
        
        // Log successful login (now with user info)
        LoggingService.logAuth(
          authType: 'login',
          successful: true,
          authMethod: 'manual',
        );
        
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
        
        // Log failed login with attempted user info
        LoggingService.logAuth(
          authType: 'login',
          successful: false,
          errorMessage: '$errorMessage (attempted mobile: ${_mobileController.text})',
          authMethod: 'manual',
        );
        
        setState(() {
          _errorMessage = 'Login failed: $errorMessage';
        });
      }
    } catch (e) {
      // Log login error with attempted user info  
      LoggingService.logAuth(
        authType: 'login',
        successful: false,
        errorMessage: '${e.toString()} (attempted mobile: ${_mobileController.text})',
        authMethod: 'manual',
      );
      
      setState(() {
        _errorMessage = 'Error: $e';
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
      appBar: AppBar(title: const Text('Login')),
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
                          Text('Welcome Back',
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
                                onPressed: _isLoading ? null : _login,
                                child: _isLoading
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                    : const Text('Login'),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: theme.colorScheme.secondary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                padding: const EdgeInsets.symmetric(vertical: 18),
                              ),
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      Navigator.pushNamed(context, '/register');
                                    },
                              child: const Text('Register'),
                            ),
                          ),
                          const SizedBox(height: 24),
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

class UserSession {
  static String? name;
  static String? mobileNumber;
}