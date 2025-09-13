
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:developer' as developer;
import 'login_screen.dart';
import 'dart:ui';

/// Main welcome screen widget with voice interaction capabilities
/// 
/// Provides the primary interface for users to interact with Looker's
/// accessibility features through voice commands and touch interactions.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  WelcomeScreenState createState() => WelcomeScreenState();
}

/// State management for the welcome screen with voice and TTS functionality
class WelcomeScreenState extends State<WelcomeScreen> {
  // Speech recognition instance for capturing voice commands
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  // Text-to-speech instance for providing audio feedback
  final FlutterTts _tts = FlutterTts();
  
  // State tracking variables
  bool _isListening = false; // Whether speech recognition is active
  bool _ttsInitialized = false; // Whether TTS engine is ready
  String _recognizedText = ''; // Last recognized speech text

  // Backend service URLs for command processing
  late String _backendUrl; // Primary backend endpoint
  late String _fallbackBackendUrl; // Fallback endpoint for reliability

  // Retry mechanism for backend communication
  int _retryCount = 0;
  static const int _maxRetries = 2; // Maximum retry attempts for failed requests


  @override
  void initState() {
    super.initState();
    print('WelcomeScreen initState');
    
    // Initialize backend URLs from environment configuration
    // This allows for flexible deployment across different environments
    final backendIp = dotenv.env['BACKEND_IP'];
    final backendPort = dotenv.env['BACKEND_PORT'];
    final fallbackIp = dotenv.env['BACKEND_FALLBACK_IP'];
    final fallbackPort = dotenv.env['BACKEND_FALLBACK_PORT'];
    
    // Validate that all required environment variables are present
    if (backendIp == null || backendPort == null || fallbackIp == null || fallbackPort == null) {
      throw Exception('Missing BACKEND_IP, BACKEND_PORT, BACKEND_FALLBACK_IP, or BACKEND_FALLBACK_PORT in .env file');
    }
    
    // Construct backend service endpoints
    _backendUrl = 'http://$backendIp:$backendPort/command';
    _fallbackBackendUrl = 'http://$fallbackIp:$fallbackPort/command';
    
    // Provide welcome message after the widget is fully rendered
    // This ensures the TTS system is ready before speaking
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        _speak('Welcome to Looker! Say obstacle detection, navigation, or my places to proceed.');
      }
    });
  }


  Future<void> _initializeTts() async {
    if (!_ttsInitialized) {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ttsInitialized = true;
    }
  }

  Future<void> _speak(String text) async {
    if (Platform.isAndroid || Platform.isIOS) {
      await _initializeTts();
      await _tts.speak(text);
    } else {
      developer.log('TTS not supported: $text');
    }
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await _speak('Location services are disabled. Please enable them.');
      throw Exception('Location services disabled');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        await _speak('Location permission denied.');
        throw Exception('Location permission denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      await _speak('Location permission permanently denied. Please enable it in settings.');
      throw Exception('Location permission permanently denied');
    }

    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  void _startListening() async {
    if (_isListening) return;
    try {
      bool available = await _speech.initialize(
        onStatus: (status) => setState(() => _isListening = status == 'listening'),
        onError: (error) {
          developer.log('Speech error: $error');
          setState(() => _isListening = false);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Speech recognition error: ${error.errorMsg}')),
            );
          }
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
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) {
          setState(() {
            _recognizedText = result.recognizedWords.toLowerCase();
          });
          if (result.finalResult) {
            Future.delayed(const Duration(milliseconds: 2000), () {
              _processVoiceCommand(_recognizedText);
            });
          }
        },
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 5),
        localeId: 'en_US',
      );
    } catch (e) {
      developer.log('Speech initialization error: $e');
      setState(() => _isListening = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to initialize speech recognition: $e')),
        );
      }
    }
  }


  void _processVoiceCommand(String command) async {
    if (command.contains('obstacle detection')) {
      await _speak('Opening obstacle detection.');
      await _sendToBackend('obstacle_detection');
      Navigator.pushNamed(context, '/obstacle_detection');
    } else if (command.contains('navigation')) {
      _retryCount = 0;
      await _tryNavigation();
    } else if (command.contains('my places') || command.contains('saved places')) {
      Navigator.pushNamed(context, '/my_places');
    } else {
      await _speak('Command not recognized. Please say obstacle detection, navigation, or my places.');
    }
  }

  Future<void> _tryNavigation() async {
    try {
      if (_retryCount >= _maxRetries) {
        await _speak('Failed to fetch location after multiple attempts. Please check your connection.');
        return;
      }
      await _speak('Fetching your location.');
      Position position = await _getCurrentLocation();
      developer.log('Sending coordinates to backend: lat=${position.latitude}, lon=${position.longitude}');
      var response = await _sendToBackend(
        'navigation',
        latitude: position.latitude,
        longitude: position.longitude,
      );

      if (response != null && response['status'] == 'success') {
        developer.log('Backend response: ${response['address']}');
        await _speak('You are at ${response['address']}');
        Navigator.pushNamed(context, '/navigation', arguments: {
          'latitude': response['latitude'],
          'longitude': response['longitude'],
          'address': response['address'],
        });
      } else {
        developer.log('Backend response failed: $response');
        _retryCount++;
        await _speak('Failed to fetch location. Retrying attempt ${_retryCount + 1} of $_maxRetries.');
        await Future.delayed(const Duration(seconds: 2));
        await _tryNavigation();
      }
    } catch (e) {
      developer.log('Error in navigation: $e');
      _retryCount++;
      await _speak('Error fetching location: $e. Retrying attempt ${_retryCount + 1} of $_maxRetries.');
      await Future.delayed(const Duration(seconds: 2));
      await _tryNavigation();
    }
  }


  Future<Map<String, dynamic>?> _sendToBackend(
    String command, {
    double? latitude,
    double? longitude,
  }) async {
    try {
      final uri = Uri.parse(_backendUrl);
      final body = jsonEncode({
        'command': command,
        'latitude': latitude,
        'longitude': longitude,
        'name': UserSession.name,
        'mobile_number': UserSession.mobileNumber,
      });

      developer.log('Sending request to backend: $uri with body: $body');

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(seconds: 10), onTimeout: () async {
        developer.log('Request to $_backendUrl timed out, trying fallback: $_fallbackBackendUrl');
        return await http.post(
          Uri.parse(_fallbackBackendUrl),
          headers: {'Content-Type': 'application/json'},
          body: body,
        ).timeout(const Duration(seconds: 10));
      });

      developer.log('Backend response status: ${response.statusCode}, body: ${response.body}');
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        developer.log('Backend error: ${response.body}');
        return null;
      }
    } catch (e) {
      developer.log('Error sending to backend: $e');
      return null;
    }
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Welcome')),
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
                          Text('Welcome to Looker!',
                              style: theme.textTheme.headlineMedium?.copyWith(color: theme.colorScheme.primary),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 18),
                          Text('Say "obstacle detection" or "navigation" to proceed.',
                              style: theme.textTheme.bodyLarge,
                              textAlign: TextAlign.center),
                          if (_recognizedText.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 18.0),
                              child: Text('You said: $_recognizedText',
                                  style: theme.textTheme.bodyMedium,
                                  textAlign: TextAlign.center),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _isListening ? null : _startListening,
        backgroundColor: theme.colorScheme.primary,
        child: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white),
        tooltip: _isListening ? 'Listening...' : 'Tap to Speak',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
