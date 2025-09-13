
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'login_screen.dart';
import '../services/logging_service.dart';
import 'dart:ui';

/// Stateful widget for location search with voice interaction capabilities
/// 
/// Manages search functionality, results display, and accessibility features
/// for finding and navigating to specific locations or points of interest.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  SearchScreenState createState() => SearchScreenState();
}

/// State management for search screen with voice and TTS capabilities
class SearchScreenState extends State<SearchScreen> {
  // Backend service URL for location search requests
  late String _backendUrl;
  
  // State management variables for search operations
  bool _isLoading = false; // Loading state during search operations
  Map<String, dynamic>? _searchResult; // Current search result data
  String _errorMessage = ''; // Error message display for failed searches
  
  // Voice and audio systems for accessibility
  final FlutterTts _tts = FlutterTts(); // Text-to-speech for result announcements
  final stt.SpeechToText _speech = stt.SpeechToText(); // Speech recognition for voice search
  
  // Voice interaction state tracking
  bool _isListening = false; // Voice input active state
  bool _isSpeaking = false; // TTS output active state
  String _lastResultAnnouncement = ''; // Cache for result replay functionality

  @override
  void initState() {
    super.initState();
    
    // Initialize backend service URL from environment configuration
    final backendIp = dotenv.env['BACKEND_IP'];
    final backendPort = dotenv.env['BACKEND_PORT'];
    if (backendIp == null || backendPort == null) {
      throw Exception('Missing BACKEND_IP or BACKEND_PORT in .env file');
    }
    _backendUrl = 'http://$backendIp:$backendPort';
    
    // Initialize voice and speech systems for accessibility
    _initializeTts();
    _initializeSpeech();
    
    // Auto-replay last search result for accessibility continuity
    // This helps users who return to the search screen to hear previous results
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_searchResult != null && _lastResultAnnouncement.isNotEmpty) {
        _announceResult(_searchResult!['address']?.toString() ?? 'Unknown destination');
      }
    });
  }

  /// Initialize text-to-speech system with optimal settings for accessibility
  /// 
  /// Configures TTS with appropriate speech rate, volume, and language
  /// settings to ensure clear and understandable audio feedback.
  Future<void> _initializeTts() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _tts.setCompletionHandler(() {
        setState(() => _isSpeaking = false);
      });
      _tts.setErrorHandler((msg) {
        setState(() => _isSpeaking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('TTS error: $msg')),
        );
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to initialize text-to-speech')),
      );
    }
  }

  Future<void> _initializeSpeech() async {
    try {
      bool available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          setState(() {
            _isListening = false;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Speech error: ${error.errorMsg}')),
            );
          });
        },
      );
      if (!available) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Speech recognition not available')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to initialize speech recognition')),
      );
    }
  }

  Future<void> _speak(String text) async {
    if (_isSpeaking) return;
    setState(() => _isSpeaking = true);
    try {
      await _tts.speak(text.replaceAll(',', ' '));
    } catch (e) {
      setState(() => _isSpeaking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to speak text')),
      );
    }
  }

  void _startListening() async {
    if (_isListening || _isSpeaking) return;

    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        String recognizedText = result.recognizedWords.toLowerCase().trim();
        if (result.finalResult) {
          setState(() => _isListening = false);
          if (recognizedText.contains('navigate') && _searchResult != null) {
            final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
            final currentLat = args?['current_latitude']?.toDouble() ?? 0.0;
            final currentLng = args?['current_longitude']?.toDouble() ?? 0.0;
            final currentAddress = args?['current_address'] ?? 'Unknown location';
            Navigator.pushNamed(
              context,
              '/navigate',
              arguments: {
                'current_latitude': currentLat,
                'current_longitude': currentLng,
                'current_address': currentAddress,
                'destination_place_id': _searchResult!['place_id'],
                'destination_latitude': _searchResult!['latitude'],
                'destination_longitude': _searchResult!['longitude'],
                'destination_address': _searchResult!['address'] ?? 'Unknown destination',
              },
            );
          } else if (recognizedText.contains('back')) {
            Navigator.pop(context);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Say "navigate" or "back"')),
            );
          }
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
      localeId: 'en_US',
    );
  }

  Future<void> _announceResult(String address) async {
    String announcement = 'Destination found: $address.';
    
    // Add additional details if available
    if (_searchResult != null) {
      final latitude = _searchResult!['latitude'];
      final longitude = _searchResult!['longitude'];
      if (latitude != null && longitude != null) {
        announcement += ' Location coordinates confirmed.';
      }
    }
    
    announcement += ' Say navigate to start turn-by-turn directions, or say back to return.';
    _lastResultAnnouncement = announcement;
    await _speak(announcement);
    //  not set _hasSpokenResult here, so replay can be triggered again
  }

  Future<void> _fetchSearchResult(String query) async {
    // Log search attempt
    LoggingService.logUserAction(
      action: 'search_attempt',
      message: 'User initiated search',
      metadata: {
        'query': query,
        'user_name': UserSession.name,
        'user_mobile': UserSession.mobileNumber,
      },
      screen: 'SearchScreen',
    );
    
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      // _hasSpokenResult = false; // Remove this line
    });
    await _speak('Loading search results');
    await _tts.awaitSpeakCompletion(true);

    try {
      final uri = Uri.parse('$_backendUrl/search?query=${Uri.encodeQueryComponent(query)}&name=${Uri.encodeQueryComponent(UserSession.name ?? '')}&mobile_number=${Uri.encodeQueryComponent(UserSession.mobileNumber ?? '')}');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final address = data['address']?.toString() ?? 'Unknown destination';
          
          // Log successful search
          LoggingService.logSearch(
            query: query,
            resultCount: 1,
            location: address,
            successful: true,
          );
          
          setState(() {
            _searchResult = data;
            _isLoading = false;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _announceResult(address);
          });
        } else {
          final errorMessage = data['message'] ?? 'Search failed';
          
          // Log failed search
          LoggingService.logSearch(
            query: query,
            resultCount: 0,
            successful: false,
          );
          
          setState(() {
            _errorMessage = errorMessage;
            _isLoading = false;
          });
          await _speak('$_errorMessage. Say back to return.');
        }
      } else {
        // Log search error
        LoggingService.logSearch(
          query: query,
          resultCount: 0,
          successful: false,
        );
        
        setState(() {
          _errorMessage = 'Failed to connect to backend';
          _isLoading = false;
        });
        await _speak('$_errorMessage. Say back to return.');
      }
    } catch (e) {
      // Log search exception
      LoggingService.logSearch(
        query: query,
        resultCount: 0,
        successful: false,
      );
      
      LoggingService.logError(
        error: e.toString(),
        context: 'SearchScreen._fetchSearchResult',
        additionalData: {'query': query},
      );
      
      setState(() {
        _errorMessage = 'Error: $e';
        _isLoading = false;
      });
      await _speak('$_errorMessage. Say back to return.');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
    final query = args?['query'] ?? '';
    if (query.isNotEmpty) {
      _fetchSearchResult(query);
    } else {
      _speak('No query provided. Say back to return.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
    // final query = args?['query'] ?? 'No query provided';
    final currentLat = args?['current_latitude']?.toDouble() ?? 0.0;
    final currentLng = args?['current_longitude']?.toDouble() ?? 0.0;
    final currentAddress = args?['current_address'] ?? 'Unknown location';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search Places'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage.isNotEmpty
                ? Center(child: Text(_errorMessage, style: const TextStyle(color: Colors.red)))
                : _searchResult != null
                    ? Center(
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
                                padding: const EdgeInsets.all(32.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Icon(Icons.place, color: Theme.of(context).iconTheme.color, size: 40),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Found:',
                                      style: Theme.of(context).textTheme.titleLarge,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _searchResult!['address'] ?? 'Unknown destination',
                                      style: Theme.of(context).textTheme.bodyLarge,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 10),
                                    Text('Latitude: ${_searchResult!['latitude']}'),
                                    Text('Longitude: ${_searchResult!['longitude']}'),
                                    const SizedBox(height: 20),
                                    ElevatedButton.icon(
                                      icon: Icon(Icons.navigation, color: Colors.white),
                                      onPressed: () {
                                        Navigator.pushNamed(
                                          context,
                                          '/navigate',
                                          arguments: {
                                            'current_latitude': currentLat,
                                            'current_longitude': currentLng,
                                            'current_address': currentAddress,
                                            'destination_place_id': _searchResult!['place_id'],
                                            'destination_latitude': _searchResult!['latitude'],
                                            'destination_longitude': _searchResult!['longitude'],
                                            'destination_address': _searchResult!['address'] ?? 'Unknown destination',
                                          },
                                        );
                                      },
                                      label: const Text('Navigate'),
                                      style: ElevatedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text('No query provided.', style: Theme.of(context).textTheme.bodyLarge),
                      ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _startListening,
        backgroundColor: Theme.of(context).colorScheme.primary,
        child: Icon(_isListening ? Icons.mic : Icons.mic_none, color: Colors.white),
        tooltip: _isListening ? 'Listening...' : 'Voice command',
        elevation: 6,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    super.dispose();
  }
}
