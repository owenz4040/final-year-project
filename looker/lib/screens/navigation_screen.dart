

import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:async'; // Added for Completer
import '../services/logging_service.dart';
import 'dart:ui';

/// Stateful widget managing interactive navigation with Google Maps
/// 
/// Combines mapping functionality with accessibility features to provide
/// comprehensive navigation assistance for all users.
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  NavigationScreenState createState() => NavigationScreenState();
}

/// State management for navigation screen with maps and voice interaction
class NavigationScreenState extends State<NavigationScreen> {
  // Google Maps controller for map interaction and manipulation
  GoogleMapController? _mapController;
  
  // Text input controller for destination search
  final TextEditingController _searchController = TextEditingController();
  
  // Speech recognition system for voice commands
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  // Text-to-speech system for audio feedback and guidance
  final FlutterTts _tts = FlutterTts();
  
  // State tracking variables for voice and audio systems
  bool _isListening = false; // Voice input active state
  bool _isSpeaking = false; // TTS audio output active state
  bool _promptSpoken = false; // Whether initial prompt has been announced
  bool _locationAnnounced = false; // Whether current location has been announced

  @override
  void initState() {
    super.initState();
    
    // Configure text-to-speech event handlers for state management
    _tts.setStartHandler(() {
      setState(() {
        _isSpeaking = true; // Update UI to reflect active speech
      });
    });
    
    _tts.setCompletionHandler(() {
      setState(() {
        _isSpeaking = false; // Update UI when speech completes
      });
    });
    
    _tts.setErrorHandler((msg) {
      setState(() {
        _isSpeaking = false; // Handle TTS errors gracefully
      });
    });
    
    // Initialize speech recognition system for voice commands
    _initializeSpeech();
    
    // Note: Initial voice prompt will be triggered after location is available
    // This ensures contextual and relevant audio feedback for users
  }

  Future<void> _initializeSpeech() async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          developer.log('Speech status: $status');
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          developer.log('Speech error: $error');
          setState(() {
            _isListening = false;
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Speech recognition error:  {error.errorMsg}')),
              );
            }
          });
        },
      );
      if (!available && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition not available on this device')),
        );
      }
    } catch (e) {
      developer.log('Speech initialization error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to initialize speech recognition')),
        );
      }
    }
  }

  Future<void> _speakPrompt() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    // Wait for any current speech to finish
    while (_isSpeaking) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    await _tts.speak('Where do you want to go?');
  }

  Future<void> _announceLocation(String address) async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);

    // Temporarily override the completion handler for this announcement
    _tts.setCompletionHandler(() {
      setState(() {
        _isSpeaking = false;
        if (!_promptSpoken) {
          _speakPrompt();
          _promptSpoken = true;
        }
      });
    });

    setState(() {
      _isSpeaking = true;
    });
    await _tts.speak('Your current location is $address');
  }

  void _startListening() async {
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
    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        setState(() {
          _searchController.text = result.recognizedWords;
        });
        if (result.finalResult) {
          setState(() => _isListening = false);
          if (_searchController.text.trim().isNotEmpty) {
            if (!mounted) return;
            _navigateToSearch(_searchController.text.trim());
          }
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 5),
      localeId: 'en_US',
    );
  }

  void _navigateToSearch(String query) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
    final currentLatitude = args?['latitude']?.toDouble() ?? 0.0;
    final currentLongitude = args?['longitude']?.toDouble() ?? 0.0;
    final currentAddress = args?['address'] ?? 'Unknown location';
    
    // Log navigation event
    LoggingService.logNavigation(
      from: 'NavigationScreen',
      to: 'SearchScreen',
      destination: query,
      routeData: {
        'current_latitude': currentLatitude,
        'current_longitude': currentLongitude,
        'current_address': currentAddress,
        'search_query': query,
      },
    );
    
    Navigator.pushNamed(
      context,
      '/search',
      arguments: {
        'query': query,
        'current_latitude': currentLatitude,
        'current_longitude': currentLongitude,
        'current_address': currentAddress,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
    double latitude = args?['latitude']?.toDouble() ?? 0.0;
    double longitude = args?['longitude']?.toDouble() ?? 0.0;
    String address = args?['address'] ?? 'Unknown location';
    // Announce location first, then prompt, only once per session
    if ((latitude != 0.0 || longitude != 0.0) && !_locationAnnounced) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_locationAnnounced) {
          _announceLocation(address);
          setState(() {
            _locationAnnounced = true;
          });
        }
      });
    }

    if (latitude == 0.0 && longitude == 0.0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Navigation')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Failed to load location.'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/'),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Navigation')),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(latitude, longitude),
              zoom: 15.0,
            ),
            markers: {
              Marker(
                markerId: const MarkerId('current_location'),
                position: LatLng(latitude, longitude),
                infoWindow: InfoWindow(title: 'You are here', snippet: address),
              ),
            },
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
            },
            liteModeEnabled: true,
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
          ),
          Positioned(
            top: 32,
            left: 16,
            right: 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Card(
                  elevation: 12,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  color: Colors.white.withOpacity(0.75),
                  shadowColor: Theme.of(context).colorScheme.primary.withOpacity(0.15),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Where do you want to go?',
                              prefixIcon: Icon(Icons.search, color: Theme.of(context).iconTheme.color),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (value) {
                              if (value.trim().isNotEmpty) {
                                _navigateToSearch(value.trim());
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _startListening,
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white),
        tooltip: _isListening ? 'Listening...' : 'Speak Destination',
        elevation: 6,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _mapController?.dispose();
    _searchController.dispose();
    super.dispose();
  }
}
