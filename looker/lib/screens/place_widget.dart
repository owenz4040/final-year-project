
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'login_screen.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:geolocator/geolocator.dart';
import 'dart:developer' as developer;

/// Stateful widget for managing and navigating to saved places
/// 
/// Provides comprehensive place management with voice interaction
/// and accessibility features for easy navigation to favorite locations.
class PlaceWidget extends StatefulWidget {
  const PlaceWidget({Key? key}) : super(key: key);

  @override
  State<PlaceWidget> createState() => _PlaceWidgetState();
}

/// State management for saved places with voice interaction capabilities
class _PlaceWidgetState extends State<PlaceWidget> {
  // Data management for saved places
  List<Map<String, dynamic>> _places = []; // List of user's saved places
  bool _isLoading = true; // Loading state during data fetch
  String? _error; // Error message display for failed operations
  int? _selectedIndex; // Currently selected place index for voice interaction
  
  // Voice and audio systems for accessibility
  final FlutterTts _tts = FlutterTts(); // Text-to-speech for place announcements
  final stt.SpeechToText _speech = stt.SpeechToText(); // Speech recognition for voice commands
  
  // Voice interaction state tracking
  bool _isListening = false; // Voice input active state
  bool _speechInitialized = false; // Speech recognition initialization status
  bool _ttsSpeaking = false; // TTS output active state

  @override
  void initState() {
    super.initState();
    // Initialize voice and audio systems for accessibility
    _initializeTts();
    _initializeSpeech();
    // Load user's saved places from backend
    _fetchPlaces();
  }

  /// Initialize text-to-speech system with accessibility-optimized settings
  /// 
  /// Configures TTS for clear place announcements and navigation guidance
  /// with appropriate speech rate and volume for accessibility users.
  Future<void> _initializeTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5); // Slower rate for better comprehension
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    
    // Set up TTS state handlers for UI feedback
    _tts.setStartHandler(() {
      setState(() => _ttsSpeaking = true);
    });
    
    _tts.setCompletionHandler(() {
      setState(() => _ttsSpeaking = false);
    });
    
    _tts.setErrorHandler((msg) {
      setState(() => _ttsSpeaking = false);
    });
  }

  Future<void> _speakAndWait(String text) async {
    await _tts.speak(text);
    await Future.delayed(Duration(milliseconds: (text.length * 100).clamp(1000, 3000)));
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await _speakAndWait('Location services are disabled. Please enable them.');
      throw Exception('Location services disabled');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        await _speakAndWait('Location permission denied.');
        throw Exception('Location permission denied');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      await _speakAndWait('Location permission permanently denied. Please enable it in settings.');
      throw Exception('Location permission permanently denied');
    }

    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }


  int? _parseNumberFromText(String text) {
    // First try to parse as digit
    final digit = int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), ''));
    if (digit != null && digit > 0) return digit;
    
    // Try to parse written numbers
    final lowerText = text.toLowerCase().trim();
    final numberWords = {
      'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5,
      'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
      'first': 1, 'second': 2, 'third': 3, 'fourth': 4, 'fifth': 5,
      'sixth': 6, 'seventh': 7, 'eighth': 8, 'ninth': 9, 'tenth': 10,
    };
    
    for (final entry in numberWords.entries) {
      if (lowerText.contains(entry.key)) {
        return entry.value;
      }
    }
    
    return null;
  }

  Future<void> _initializeSpeech() async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          setState(() => _isListening = status == 'listening');
          developer.log('Speech status: $status');
        },
        onError: (error) {
          setState(() => _isListening = false);
          developer.log('Speech error: ${error.errorMsg}');
          
          String errorMessage = 'Speech recognition error.';
          if (error.errorMsg == 'error_no_match') {
            errorMessage = 'Could not understand. Please try speaking more clearly.';
          } else if (error.errorMsg == 'error_network') {
            errorMessage = 'Network error. Please check your connection.';
          } else if (error.errorMsg == 'error_network_timeout') {
            errorMessage = 'Network timeout. Please try again.';
          } else if (error.errorMsg == 'error_audio') {
            errorMessage = 'Audio error. Please check your microphone.';
          }
          
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                duration: const Duration(seconds: 3),
                action: SnackBarAction(
                  label: 'Retry',
                  onPressed: () {
                    // Retry the last action
                    if (_selectedIndex != null) {
                      _listenForConfirmation(_places[_selectedIndex!]);
                    } else {
                      _listenForNumberedChoice();
                    }
                  },
                ),
              ),
            );
          }
          _speakAndWait(errorMessage);
        },
      );
      setState(() => _speechInitialized = available);
      if (!available) {
        developer.log('Speech recognition not available');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Speech recognition not available on this device')),
          );
        }
      }
    } catch (e) {
      developer.log('Speech initialization error: $e');
      setState(() => _speechInitialized = false);
    }
  }

  Future<void> _fetchPlaces() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final backendIp = dotenv.env['BACKEND_IP'];
      final backendPort = dotenv.env['BACKEND_PORT'];
      final url = Uri.parse('http://$backendIp:$backendPort/myplaces?user_name=${Uri.encodeComponent(UserSession.name ?? '')}&user_mobile=${Uri.encodeComponent(UserSession.mobileNumber ?? '')}');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _places = List<Map<String, dynamic>>.from(data['places']);
          _isLoading = false;
        });
        if (_places.isNotEmpty) {
          String numbered = _places.asMap().entries.map((e) => 'Option ${e.key + 1}: ${e.value['destination_name']}').join('. ');
          await _speakAndWait('Here are your saved places. $numbered. Tap the microphone button and say the option number to select.');
        } else {
          await _speakAndWait('You have no saved places.');
        }
      } else {
        setState(() { _error = 'Failed to fetch places.'; _isLoading = false; });
        await _speakAndWait('Failed to fetch your saved places.');
      }
    } catch (e) {
      setState(() { _error = 'Error fetching places.'; _isLoading = false; });
      await _speakAndWait('Error fetching your saved places.');
    }
  }

  void _listenForNumberedChoice() async {
    if (_isListening || !_speechInitialized || _ttsSpeaking) return;
    
    // Stop any ongoing speech recognition
    if (_speech.isListening) {
      await _speech.stop();
    }
    
    try {
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) async {
          final spoken = result.recognizedWords.trim().toLowerCase();
          developer.log('Numbered choice result: $spoken');
          if (result.finalResult && spoken.isNotEmpty) {
            setState(() => _isListening = false);
            await _speech.stop();
            
            final number = _parseNumberFromText(spoken);
            developer.log('Parsed number: $number');
            
            if (number != null && number > 0 && number <= _places.length) {
              _onPlaceTap(number - 1);
            } else {
              await _speakAndWait('No such option. Please say a valid option number between 1 and ${_places.length}.');
            }
          } else if (result.finalResult && spoken.isEmpty) {
            setState(() => _isListening = false);
            await _speech.stop();
            await _speakAndWait('I did not hear anything. Please try again.');
          }
        },
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        localeId: 'en_US',
        partialResults: false,
        cancelOnError: false,
      );
    } catch (e) {
      developer.log('Error in numbered choice: $e');
      setState(() => _isListening = false);
      await _speech.stop();
      await _speakAndWait('Error listening for choice. Please try again.');
    }
  }

  void _onPlaceTap(int index) async {
    setState(() { _selectedIndex = index; });
    final place = _places[index];
    await _speakAndWait('Do you want to navigate to ${place['destination_name']}? Tap the microphone and say yes or no.');
  }

  void _listenForConfirmation(Map<String, dynamic> place) async {
    if (_isListening || !_speechInitialized || _ttsSpeaking) return;
    
    // Stop any ongoing speech recognition
    if (_speech.isListening) {
      await _speech.stop();
    }
    
    try {
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) async {
          final spoken = result.recognizedWords.trim().toLowerCase();
          developer.log('Confirmation result: $spoken');
          if (result.finalResult && spoken.isNotEmpty) {
            setState(() => _isListening = false);
            await _speech.stop();
            
            if (spoken.contains('yes') || spoken.contains('yeah') || spoken.contains('sure') || spoken.contains('okay')) {
              await _speakAndWait('Getting your current location for navigation...');
              try {
                Position currentPosition = await _getCurrentLocation();
                await _speakAndWait('Starting navigation to ${place['destination_name']}');
                Navigator.pushNamed(context, '/navigate', arguments: {
                  'current_latitude': currentPosition.latitude,
                  'current_longitude': currentPosition.longitude,
                  'destination_address': place['destination_name'],
                  'destination_latitude': place['latitude'],
                  'destination_longitude': place['longitude'],
                  'destination_place_id': '', // Optional, can be empty
                });
              } catch (e) {
                await _speakAndWait('Failed to get current location. Please check location permissions.');
                developer.log('Location error: $e');
              }
            } else if (spoken.contains('no') || spoken.contains('nope') || spoken.contains('cancel')) {
              await _speakAndWait('Cancelled navigation.');
            } else {
              await _speakAndWait('Please say yes or no clearly.');
            }
          } else if (result.finalResult && spoken.isEmpty) {
            setState(() => _isListening = false);
            await _speech.stop();
            await _speakAndWait('I did not hear anything. Please say yes or no.');
          }
        },
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
        localeId: 'en_US',
        partialResults: false,
        cancelOnError: false,
      );
    } catch (e) {
      developer.log('Error in confirmation: $e');
      setState(() => _isListening = false);
      await _speech.stop();
      await _speakAndWait('Error listening for confirmation. Please try again.');
    }
  }

  void _onMicPressed() async {
    if (_isListening || !_speechInitialized || _ttsSpeaking) return;
    
    // Stop any ongoing speech recognition
    if (_speech.isListening) {
      await _speech.stop();
    }
    
    try {
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) async {
          final spoken = result.recognizedWords.trim().toLowerCase();
          developer.log('Mic result: $spoken');
          
          if (result.finalResult && spoken.isNotEmpty) {
            setState(() => _isListening = false);
            await _speech.stop();
            
            // First try to parse as a number
            final number = _parseNumberFromText(spoken);
            if (number != null && number > 0 && number <= _places.length) {
              _onPlaceTap(number - 1);
              return;
            }
            
            // Then try to match place names
            final match = _places.indexWhere((p) {
              final placeName = (p['destination_name'] ?? '').toString().toLowerCase();
              return placeName.contains(spoken) || spoken.contains(placeName);
            });
            
            if (match != -1) {
              _onPlaceTap(match);
            } else if (_selectedIndex != null) {
              // If a place is selected, treat this as confirmation
              final place = _places[_selectedIndex!];
              if (spoken.contains('yes') || spoken.contains('yeah') || spoken.contains('sure') || spoken.contains('okay')) {
                await _speakAndWait('Getting your current location for navigation...');
                try {
                  Position currentPosition = await _getCurrentLocation();
                  await _speakAndWait('Starting navigation to ${place['destination_name']}');
                  Navigator.pushNamed(context, '/navigate', arguments: {
                    'current_latitude': currentPosition.latitude,
                    'current_longitude': currentPosition.longitude,
                    'destination_address': place['destination_name'],
                    'destination_latitude': place['latitude'],
                    'destination_longitude': place['longitude'],
                    'destination_place_id': '', // Optional, can be empty
                  });
                } catch (e) {
                  await _speakAndWait('Failed to get current location. Please check location permissions.');
                  developer.log('Location error: $e');
                }
              } else if (spoken.contains('no') || spoken.contains('nope') || spoken.contains('cancel')) {
                await _speakAndWait('Cancelled navigation.');
              } else {
                await _speakAndWait('Please say yes or no clearly.');
              }
            } else {
              await _speakAndWait('No saved place matches your input. Please try again.');
            }
          }
        },
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 2),
        localeId: 'en_US',
      );
    } catch (e) {
      developer.log('Error in mic: $e');
      setState(() => _isListening = false);
      await _speech.stop();
      await _speakAndWait('Error listening. Please try again.');
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My Places')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _places.isEmpty
                  ? const Center(child: Text('No saved places.'))
                  : ListView.builder(
                      itemCount: _places.length,
                      itemBuilder: (context, index) {
                        final place = _places[index];
                        return ListTile(
                          title: Text(place['destination_name'] ?? ''),
                          subtitle: Text('Lat: ${place['latitude']}, Lng: ${place['longitude']}'),
                          selected: _selectedIndex == index,
                          onTap: () => _onPlaceTap(index),
                        );
                      },
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: _onMicPressed,
        backgroundColor: theme.colorScheme.primary,
        child: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white),
        tooltip: _isListening ? 'Listening...' : 'Tap to Speak',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
} 