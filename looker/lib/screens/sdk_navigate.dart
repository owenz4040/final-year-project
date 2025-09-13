
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:location/location.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:developer' as developer;
import 'login_screen.dart';

/// Stateful widget for advanced navigation with turn-by-turn guidance
/// 
/// Provides comprehensive navigation features including real-time tracking,
/// route visualization, and accessibility-focused voice guidance.
class NavigationSDKScreen extends StatefulWidget {
  const NavigationSDKScreen({super.key});

  @override
  NavigationSDKScreenState createState() => NavigationSDKScreenState();
}

/// State management for advanced navigation with real-time tracking
class NavigationSDKScreenState extends State<NavigationSDKScreen> {
  // Google Maps controller for map interaction and camera control
  GoogleMapController? _mapController;
  
  // Backend service URL for routing and navigation data
  late final String _backendUrl;
  
  // Map visualization elements
  final Set<Marker> _markers = {}; // Origin, destination, and waypoint markers
  final Set<Polyline> _polylines = {}; // Route visualization lines
  
  // State management for navigation operations
  bool _isLoading = false; // Loading state during route calculation
  String _errorMessage = ''; // Error display for navigation issues
  
  // Location tracking system
  final Location _location = Location();
  StreamSubscription<LocationData>? _locationSubscription; // Real-time location updates
  
  // Text-to-speech system for voice guidance
  final FlutterTts _tts = FlutterTts();
  
  // Navigation state and route information
  List<Map<String, dynamic>> _steps = []; // Turn-by-turn navigation steps
  double _currentLat = 0.0; // Current user latitude
  double _currentLng = 0.0; // Current user longitude
  int _currentStepIndex = 0; // Current navigation step index
  bool _isNavigating = false; // Active navigation state
  
  // Timer management for voice announcements and progress tracking
  Timer? _ttsTimer; // Timer for periodic voice guidance
  Timer? _progressTimer; // Timer for navigation progress updates
  
  // Route information display
  String _totalDistance = ''; // Total route distance
  String _totalDuration = ''; // Estimated travel duration
  bool _isPlaceAlreadySaved = false; // Whether destination is saved
  double _lastAnnouncedDistance = 0.0; // Track milestone announcements for accessibility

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
    _initTts();
    _startLocationTracking();
  }

  Future<void> _initTts() async {
    try {
      if (!(await _tts.isLanguageAvailable('en-US'))) {
        setState(() => _errorMessage = 'TTS language not available');
        developer.log('TTS error: English language not available');
        return;
      }
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      developer.log('TTS initialized successfully');
    } catch (e) {
      developer.log('TTS initialization error: $e');
      setState(() => _errorMessage = 'TTS initialization failed');
    }
  }

  Future<void> _startLocationTracking() async {
    try {
      bool serviceEnabled = await _location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await _location.requestService();
        if (!serviceEnabled) {
          setState(() => _errorMessage = 'Location service disabled');
          _speakInstruction('Please enable location services');
          return;
        }
      }

      PermissionStatus permission = await _location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await _location.requestPermission();
        if (permission != PermissionStatus.granted) {
          setState(() => _errorMessage = 'Location permission denied');
          _speakInstruction('Location permission required');
          return;
        }
      }

      await _location.changeSettings(
        interval: 5000,
        distanceFilter: 10,
      );

      _locationSubscription = _location.onLocationChanged.listen((LocationData loc) {
        if (loc.latitude != null && loc.longitude != null) {
          setState(() {
            _currentLat = loc.latitude!;
            _currentLng = loc.longitude!;
            _updateCurrentLocationMarker();
          });
          
          // Get destination coordinates for distance calculations
          final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
          final destinationLat = args?['destination_latitude']?.toDouble() ?? 0.0;
          final destinationLng = args?['destination_longitude']?.toDouble() ?? 0.0;
          
          compute(_checkRouteDeviationIsolate, {
            'currentLat': _currentLat,
            'currentLng': _currentLng,
            'steps': _steps,
            'currentStepIndex': _currentStepIndex,
            'polylines': _polylines,
            'isNavigating': _isNavigating,
            'destinationLat': destinationLat,
            'destinationLng': destinationLng,
            'lastAnnouncedDistance': _lastAnnouncedDistance,
          }).then((result) {
            if (result['speak'] != null) {
              _speakInstruction(result['speak']);
            }
            if (result['updateLastAnnouncedDistance'] != null) {
              _lastAnnouncedDistance = result['updateLastAnnouncedDistance'];
            }
            if (result['nextStep'] == true) {
              setState(() => _currentStepIndex++);
            }
            if (result['recalculate'] == true) {
              final route = ModalRoute.of(context);
              if (route != null && route.settings.arguments != null) {
                final args = route.settings.arguments as Map<String, dynamic>?;
                if (args != null) {
                  _progressTimer?.cancel(); // Stop current progress timer
                  _speakInstruction('You have deviated from the route. Recalculating navigation.');
                  _fetchNavigationRoute(args);
                }
              }
            }
            if (result['arrived'] == true) {
              setState(() => _isNavigating = false);
              _progressTimer?.cancel(); // Stop progress announcements
              final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
              final destinationName = args?['destination_address'] ?? 'your destination';
              _speakInstruction('You have arrived at $destinationName. Navigation complete.');
            }
          });
        }
      });
      developer.log('Location tracking started');
    } catch (e) {
      developer.log('Location tracking error: $e');
      setState(() => _errorMessage = 'Location tracking failed');
      _speakInstruction('Error starting location tracking');
    }
  }

  void _updateCurrentLocationMarker() {
    setState(() {
      _markers.removeWhere((m) => m.markerId.value == 'current_location');
      _markers.add(
        Marker(
          markerId: const MarkerId('current_location'),
          position: LatLng(_currentLat, _currentLng),
          infoWindow: const InfoWindow(title: 'You are here'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
      );
    });
  }

  static Map<String, dynamic> _checkRouteDeviationIsolate(Map<String, dynamic> params) {
    final double currentLat = params['currentLat'];
    final double currentLng = params['currentLng'];
    final List<Map<String, dynamic>> steps = List<Map<String, dynamic>>.from(params['steps']);
    final int currentStepIndex = params['currentStepIndex'];
    final Set<Polyline> polylines = params['polylines'] as Set<Polyline>;
    final bool isNavigating = params['isNavigating'];
    final double destinationLat = params['destinationLat'] ?? 0.0;
    final double destinationLng = params['destinationLng'] ?? 0.0;
    final double lastAnnouncedDistance = params['lastAnnouncedDistance'] ?? 0.0;

    final result = <String, dynamic>{};

    if (!isNavigating || steps.isEmpty || currentStepIndex >= steps.length) {
      return result;
    }

    final currentStep = steps[currentStepIndex];
    final stepEndLat = currentStep['end_location']['lat'] as double;
    final stepEndLng = currentStep['end_location']['lng'] as double;
    final distanceToStepEnd = _calculateDistance(currentLat, currentLng, stepEndLat, stepEndLng);

    // Calculate direct distance to destination for milestone announcements
    if (destinationLat != 0.0 && destinationLng != 0.0) {
      final distanceToDestination = _calculateDistance(currentLat, currentLng, destinationLat, destinationLng);
      final distanceKm = distanceToDestination / 1000;
      
      // Check for major milestones and only announce if significantly different from last announcement
      bool shouldAnnounce = false;
      String milestoneMessage = '';
      double milestoneDistance = 0.0;
      
      if (distanceKm >= 5.0 && (lastAnnouncedDistance == 0.0 || lastAnnouncedDistance - distanceToDestination > 1000)) {
        milestoneMessage = 'You are ${distanceKm.toStringAsFixed(1)} kilometers away from your destination.';
        milestoneDistance = distanceToDestination;
        shouldAnnounce = true;
      } else if (distanceKm >= 2.0 && distanceKm < 5.0 && (lastAnnouncedDistance == 0.0 || lastAnnouncedDistance - distanceToDestination > 500)) {
        milestoneMessage = 'You are ${distanceKm.toStringAsFixed(1)} kilometers away from your destination.';
        milestoneDistance = distanceToDestination;
        shouldAnnounce = true;
      } else if (distanceKm >= 1.0 && distanceKm < 2.0 && (lastAnnouncedDistance == 0.0 || lastAnnouncedDistance - distanceToDestination > 300)) {
        milestoneMessage = 'You are ${distanceKm.toStringAsFixed(1)} kilometers away from your destination.';
        milestoneDistance = distanceToDestination;
        shouldAnnounce = true;
      } else if (distanceToDestination <= 500 && distanceToDestination > 200 && (lastAnnouncedDistance == 0.0 || lastAnnouncedDistance - distanceToDestination > 100)) {
        milestoneMessage = 'You are ${distanceToDestination.round()} meters away from your destination.';
        milestoneDistance = distanceToDestination;
        shouldAnnounce = true;
      }
      
      if (shouldAnnounce) {
        result['speak'] = milestoneMessage;
        result['updateLastAnnouncedDistance'] = milestoneDistance;
      }
    }

    if (distanceToStepEnd < 50 && distanceToStepEnd > 10) {
      // Clean instruction for TTS
      String instruction = currentStep['instruction'];
      if (instruction.contains('Restricted usage road')) {
        instruction = instruction.replaceAll('Restricted usage road', '').trim();
      }
      
      // Convert distance to kilometers for announcement
      String distanceInKm = _convertStepDistanceToKilometersStatic(currentStep['distance_text']);
      result['speak'] = 'In $distanceInKm, $instruction';
    }

    if (distanceToStepEnd < 10) {
      if (currentStepIndex + 1 < steps.length) {
        result['nextStep'] = true;
        String nextInstruction = steps[currentStepIndex + 1]['instruction'];
        if (nextInstruction.contains('Restricted usage road')) {
          nextInstruction = nextInstruction.replaceAll('Restricted usage road', '').trim();
        }
        result['speak'] = nextInstruction;
      } else {
        // When approaching the destination, announce final distance
        if (destinationLat != 0.0 && destinationLng != 0.0) {
          final finalDistance = _calculateDistance(currentLat, currentLng, destinationLat, destinationLng);
          if (finalDistance <= 50) {
            result['speak'] = 'You are ${finalDistance.round()} meters from your destination.';
          }
        }
        result['arrived'] = true;
      }
    }

    if (polylines.isNotEmpty) {
      final List<LatLng> polylinePoints = polylines.first.points;
      if (polylinePoints.isNotEmpty) {
        final nearestPoint = _findNearestPointOnRoute(currentLat, currentLng, polylinePoints);
        final deviation = _calculateDistance(currentLat, currentLng, nearestPoint.latitude, nearestPoint.longitude);
        if (deviation > 50 && isNavigating) {
          result['recalculate'] = true;
        }
      }
    }

    return result;
  }

  static double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371000;
    final dLat = (lat2 - lat1) * (pi / 180);
    final dLon = (lon2 - lon1) * (pi / 180);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1 * (pi / 180)) * cos(lat2 * (pi / 180)) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final distance = earthRadius * c;
    developer.log('Calculated distance from ($lat1, $lon1) to ($lat2, $lon2): $distance meters');
    return distance;
  }

  static LatLng _findNearestPointOnRoute(double lat, double lng, List<LatLng> points) {
    if (points.isEmpty) return LatLng(lat, lng);
    LatLng nearest = points[0];
    double minDistance = double.infinity;
    for (var point in points) {
      final distance = _calculateDistance(lat, lng, point.latitude, point.longitude);
      if (distance < minDistance) {
        minDistance = distance;
        nearest = point;
      }
    }
    return nearest;
  }

  static String _convertStepDistanceToKilometersStatic(String distanceText) {
    try {
      // Extract numeric value from distance text
      final RegExp numericRegex = RegExp(r'(\d+\.?\d*)');
      final match = numericRegex.firstMatch(distanceText);
      
      if (match != null) {
        double distance = double.parse(match.group(1)!);
        
        // Check if the original text contains 'km' or 'kilometers'
        if (distanceText.toLowerCase().contains('km') || distanceText.toLowerCase().contains('kilometer')) {
          return '${distance.toStringAsFixed(1)} kilometers';
        }
        // Check if it's in meters
        else if (distanceText.toLowerCase().contains('m') || distanceText.toLowerCase().contains('meter')) {
          double distanceKm = distance / 1000;
          return '${distanceKm.toStringAsFixed(2)} kilometers';
        }
        // If it's miles, convert to kilometers
        else if (distanceText.toLowerCase().contains('mi') || distanceText.toLowerCase().contains('mile')) {
          double distanceKm = distance * 1.60934;
          return '${distanceKm.toStringAsFixed(1)} kilometers';
        }
      }
      
      // If parsing fails, return original with "kilometers" appended if not present
      if (!distanceText.toLowerCase().contains('km') && !distanceText.toLowerCase().contains('kilometer')) {
        return '$distanceText in kilometers';
      }
      return distanceText;
    } catch (e) {
      return distanceText;
    }
  }

  Future<void> _speakInstruction(String instruction) async {
    try {
      // Clean instruction for TTS
      String cleanInstruction = instruction.replaceAll(RegExp(r'<[^>]*>'), '');
      if (cleanInstruction.contains('Restricted usage road')) {
        cleanInstruction = cleanInstruction.replaceAll('Restricted usage road', '').trim();
      }
      await _tts.stop();
      await _tts.speak(cleanInstruction);
      _ttsTimer?.cancel();
      _ttsTimer = Timer(const Duration(seconds: 5), () {});
      developer.log('TTS: Speaking instruction: $cleanInstruction');
    } catch (e) {
      developer.log('TTS error: $e');
      setState(() => _errorMessage = 'Voice guidance error');
    }
  }

  Future<void> _speakRouteDetails(String destinationAddress) async {
    try {
      String routeAnnouncement = 'Route to $destinationAddress calculated.';
      
      if (_totalDistance.isNotEmpty && _totalDuration.isNotEmpty) {
        // Extract and convert distance to kilometers if needed
        String distanceInKm = _convertDistanceToKilometers(_totalDistance);
        
        // Get the numeric distance value for guidance
        double distanceValue = _extractDistanceValue(distanceInKm);
        
        // Announce distance first to help user decide on transportation method
        routeAnnouncement += ' The distance is $distanceInKm.';
        
        // Provide contextual guidance based on distance
        if (distanceValue > 0) {
          if (distanceValue <= 0.5) {
            routeAnnouncement += ' This is a short walking distance.';
          } else if (distanceValue <= 1.0) {
            routeAnnouncement += ' This is a moderate walking distance.';
          } else if (distanceValue <= 2.0) {
            routeAnnouncement += ' This is a longer walk. You may consider taking a vehicle.';
          } else if (distanceValue <= 5.0) {
            routeAnnouncement += ' This is quite far for walking. Consider taking a vehicle or public transport.';
          } else {
            routeAnnouncement += ' This is a long distance. Taking a vehicle is recommended.';
          }
        }
        
        // Then announce the estimated time
        routeAnnouncement += ' Estimated walking time is $_totalDuration.';
      }
      
      routeAnnouncement += ' Starting navigation with turn by turn directions.';
      
      await _tts.stop();
      await _tts.speak(routeAnnouncement);
      developer.log('TTS: Speaking route details: $routeAnnouncement');
    } catch (e) {
      developer.log('TTS route details error: $e');
      setState(() => _errorMessage = 'Voice guidance error');
    }
  }

  void _startProgressAnnouncements() {
    // Cancel any existing timer
    _progressTimer?.cancel();
    
    // Start a timer for progress announcements every 2 minutes
    _progressTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      if (!_isNavigating || _steps.isEmpty) {
        timer.cancel();
        return;
      }
      
      _announceProgress();
    });
  }

  void _announceProgress() async {
    if (!_isNavigating || _steps.isEmpty || _currentStepIndex >= _steps.length) {
      return;
    }
    
    try {
      // Calculate remaining steps and distance along the route
      int remainingSteps = _steps.length - _currentStepIndex;
      double remainingDistance = 0.0;
      
      for (int i = _currentStepIndex; i < _steps.length; i++) {
        remainingDistance += _steps[i]['distance_meters'] as double;
      }
      
      // Also calculate direct distance to destination
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      final destinationLat = args?['destination_latitude']?.toDouble() ?? 0.0;
      final destinationLng = args?['destination_longitude']?.toDouble() ?? 0.0;
      
      String progressAnnouncement = '';
      
      if (destinationLat != 0.0 && destinationLng != 0.0) {
        double directDistance = _calculateDistance(_currentLat, _currentLng, destinationLat, destinationLng);
        String directDistanceText = _formatDistanceInKilometers(directDistance);
        String routeDistanceText = _formatDistanceInKilometers(remainingDistance);
        
        progressAnnouncement = 'Progress update: You are $directDistanceText away from your destination in a straight line. Following the route, you have $routeDistanceText remaining with $remainingSteps steps.';
      } else {
        String distanceText = _formatDistanceInKilometers(remainingDistance);
        progressAnnouncement = 'Progress update: You are $distanceText away from your destination with $remainingSteps steps remaining.';
      }
      
      await _tts.stop();
      await _tts.speak(progressAnnouncement);
      developer.log('TTS: Progress announcement: $progressAnnouncement');
    } catch (e) {
      developer.log('Progress announcement error: $e');
    }
  }

  String _convertDistanceToKilometers(String distanceText) {
    try {
      // Extract numeric value from distance text
      final RegExp numericRegex = RegExp(r'(\d+\.?\d*)');
      final match = numericRegex.firstMatch(distanceText);
      
      if (match != null) {
        double distance = double.parse(match.group(1)!);
        
        // Check if the original text contains 'km' or 'kilometers'
        if (distanceText.toLowerCase().contains('km') || distanceText.toLowerCase().contains('kilometer')) {
          return '${distance.toStringAsFixed(1)} kilometers';
        }
        // Check if it's in meters
        else if (distanceText.toLowerCase().contains('m') || distanceText.toLowerCase().contains('meter')) {
          double distanceKm = distance / 1000;
          return '${distanceKm.toStringAsFixed(1)} kilometers';
        }
        // If it's miles, convert to kilometers
        else if (distanceText.toLowerCase().contains('mi') || distanceText.toLowerCase().contains('mile')) {
          double distanceKm = distance * 1.60934;
          return '${distanceKm.toStringAsFixed(1)} kilometers';
        }
      }
      
      // If parsing fails, return original with "kilometers" appended if not present
      if (!distanceText.toLowerCase().contains('km') && !distanceText.toLowerCase().contains('kilometer')) {
        return '$distanceText in kilometers';
      }
      return distanceText;
    } catch (e) {
      developer.log('Error converting distance: $e');
      return distanceText;
    }
  }

  String _formatDistanceInKilometers(double meters) {
    if (meters < 1000) {
      return '${(meters / 1000).toStringAsFixed(2)} kilometers';
    } else {
      return '${(meters / 1000).toStringAsFixed(1)} kilometers';
    }
  }

  double _extractDistanceValue(String distanceText) {
    try {
      // Extract numeric value from distance text
      final RegExp numericRegex = RegExp(r'(\d+\.?\d*)');
      final match = numericRegex.firstMatch(distanceText);
      
      if (match != null) {
        double distance = double.parse(match.group(1)!);
        
        // If it contains 'kilometers' or 'km', return as is
        if (distanceText.toLowerCase().contains('km') || distanceText.toLowerCase().contains('kilometer')) {
          return distance;
        }
        // If it contains 'meters' or 'm', convert to kilometers
        else if (distanceText.toLowerCase().contains('m') || distanceText.toLowerCase().contains('meter')) {
          return distance / 1000;
        }
        // If it contains 'miles', convert to kilometers
        else if (distanceText.toLowerCase().contains('mi') || distanceText.toLowerCase().contains('mile')) {
          return distance * 1.60934;
        }
      }
      
      return 0.0;
    } catch (e) {
      developer.log('Error extracting distance value: $e');
      return 0.0;
    }
  }

  Future<void> _fetchNavigationRoute(Map<String, dynamic> args, {int retries = 3}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _isNavigating = true;
      _lastAnnouncedDistance = 0.0; // Reset milestone tracking for new route
    });

    final originLat = args['current_latitude']?.toDouble() ?? 0.0;
    final originLng = args['current_longitude']?.toDouble() ?? 0.0;
    final destinationAddress = args['destination_address'] ?? 'Unknown destination';
    final destinationLat = args['destination_latitude']?.toDouble() ?? 0.0;
    final destinationLng = args['destination_longitude']?.toDouble() ?? 0.0;

    // Check if destination coordinates are valid
    if (destinationLat == 0.0 || destinationLng == 0.0) {
      setState(() {
        _errorMessage = 'Invalid destination coordinates';
        _isLoading = false;
        _isNavigating = false;
      });
      _speakInstruction('Invalid destination coordinates');
      developer.log('Invalid destination coordinates: $args');
      return;
    }

    // Use current location if available, otherwise wait for location service
    final currentLat = originLat != 0.0 ? originLat : _currentLat;
    final currentLng = originLng != 0.0 ? originLng : _currentLng;

    // If we have valid current location from arguments, use it immediately
    if (originLat != 0.0 && originLng != 0.0) {
      setState(() {
        _currentLat = originLat;
        _currentLng = originLng;
        _markers.add(
          Marker(
            markerId: const MarkerId('destination'),
            position: LatLng(destinationLat, destinationLng),
            infoWindow: InfoWindow(title: 'Destination', snippet: destinationAddress),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          ),
        );
      });
    } else {
      // If we don't have current location yet, wait a bit for location service
      if (currentLat == 0.0 || currentLng == 0.0) {
        setState(() {
          _errorMessage = 'Getting your current location...';
          _isLoading = true;
        });
        _speakInstruction('Getting your current location');
        
        // Wait for location service to provide coordinates
        int attempts = 0;
        while ((_currentLat == 0.0 || _currentLng == 0.0) && attempts < 10) {
          await Future.delayed(const Duration(seconds: 1));
          attempts++;
        }
        
        if (_currentLat == 0.0 || _currentLng == 0.0) {
          setState(() {
            _errorMessage = 'Unable to get current location. Please check location permissions.';
            _isLoading = false;
            _isNavigating = false;
          });
          _speakInstruction('Unable to get current location. Please check location permissions.');
          return;
        }
      }
      
      // Set current location from location service
      setState(() {
        _currentLat = _currentLat;
        _currentLng = _currentLng;
        _markers.add(
          Marker(
            markerId: const MarkerId('destination'),
            position: LatLng(destinationLat, destinationLng),
            infoWindow: InfoWindow(title: 'Destination', snippet: destinationAddress),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          ),
        );
      });
    }

    // Create updated args with current location
    final updatedArgs = Map<String, dynamic>.from(args);
    updatedArgs['current_latitude'] = _currentLat;
    updatedArgs['current_longitude'] = _currentLng;

    final result = await compute(_performNavigationRequest, {
      'args': updatedArgs,
      'backendUrl': _backendUrl,
      'retries': retries,
    });

    setState(() {
      _isLoading = false;
      if (result['error'] != null) {
        _errorMessage = result['error'].contains('API key')
            ? 'Navigation failed: Invalid Google Maps API key. Please contact support.'
            : result['error'];
        _isNavigating = false;
        _speakInstruction(_errorMessage);
      } else {
        PolylinePoints polylinePoints = PolylinePoints();
        List<PointLatLng> points = polylinePoints.decodePolyline(result['polyline']);
        _polylines.clear();
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: points.map((point) => LatLng(point.latitude, point.longitude)).toList(),
            color: Colors.blue,
            width: 5,
          ),
        );
        _steps = List<Map<String, dynamic>>.from(result['steps']);
        _totalDistance = result['total_distance'] ?? '';
        _totalDuration = result['total_duration'] ?? '';
        _currentStepIndex = 0;
        
        // Announce route details first
        _speakRouteDetails(destinationAddress);
        
        // Start progress announcements every 2 minutes
        _startProgressAnnouncements();
        
        if (_steps.isNotEmpty) {
          String instruction = _steps[0]['instruction'];
          if (instruction.contains('Restricted usage road')) {
            instruction = instruction.replaceAll('Restricted usage road', '').trim();
          }
          // Delay the first instruction longer to let the user process distance information and decide on transportation
          Future.delayed(const Duration(seconds: 10), () {
            _speakInstruction(instruction);
          });
        }
        _mapController?.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: LatLng(
                _currentLat < destinationLat ? _currentLat : destinationLat,
                _currentLng < destinationLng ? _currentLng : destinationLng,
              ),
              northeast: LatLng(
                _currentLat > destinationLat ? _currentLat : destinationLat,
                _currentLng > destinationLng ? _currentLng : destinationLng,
              ),
            ),
            50.0,
          ),
        );
        // Check if this place is already saved
        _checkIfPlaceAlreadySaved();
      }
    });
    developer.log('Navigation response: $result');
  }

  static Future<Map<String, dynamic>> _performNavigationRequest(Map<String, dynamic> params) async {
    final args = params['args'] as Map<String, dynamic>;
    final backendUrl = params['backendUrl'] as String;
    final retries = params['retries'] as int;
    final originLat = args['current_latitude']?.toDouble() ?? 0.0;
    final originLng = args['current_longitude']?.toDouble() ?? 0.0;
    final destinationLat = args['destination_latitude']?.toDouble() ?? 0.0;
    final destinationLng = args['destination_longitude']?.toDouble() ?? 0.0;
    final destinationAddress = args['destination_address'] ?? '';

    for (int i = 0; i < retries; i++) {
      try {
        final uri = Uri.parse('$backendUrl/navigate?origin_lat=$originLat&origin_lng=$originLng&destination_lat=$destinationLat&destination_lng=$destinationLng&destination_address=${Uri.encodeComponent(destinationAddress)}');
        developer.log('Fetching navigation (Attempt ${i + 1}): $uri');
        final response = await http.get(uri).timeout(const Duration(seconds: 30));
        developer.log('Navigation response status: ${response.statusCode}, body: ${response.body}');

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['status'] == 'success' && data['polyline'] != '') {
            return {
              'polyline': data['polyline'],
              'steps': data['steps'],
              'start_address': data['start_address'],
              'end_address': data['end_address'],
              'total_distance': data['total_distance'],
              'total_duration': data['total_duration'],
            };
          } else {
            return {
              'error': data['message'] ?? 'No route found',
            };
          }
        } else {
          return {
            'error': 'Backend error: Status ${response.statusCode}, ${response.body}',
          };
        }
      } catch (e) {
        developer.log('Attempt ${i + 1} error: $e');
      }
    }
    return {
      'error': 'Failed to connect to navigation service after $retries attempts',
    };
  }

  Future<void> _saveCurrentPlace() async {
    // Use UserSession for user info
    final userName = UserSession.name ?? '';
    final userMobile = UserSession.mobileNumber ?? '';
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final destinationName = args?['destination_address'] ?? 'Unknown destination';
    final latitude = args?['destination_latitude']?.toDouble() ?? 0.0;
    final longitude = args?['destination_longitude']?.toDouble() ?? 0.0;
    
    if (userName.isEmpty || userMobile.isEmpty) {
      setState(() => _errorMessage = 'User info missing. Please log in again.');
      return;
    }
    
    if (latitude == 0.0 || longitude == 0.0) {
      setState(() => _errorMessage = 'Invalid destination coordinates.');
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      // First, check if this place is already saved
      final checkResponse = await http.get(
        Uri.parse('$_backendUrl/myplaces?user_name=$userName&user_mobile=$userMobile'),
      );
      
      if (checkResponse.statusCode == 200) {
        final data = jsonDecode(checkResponse.body);
        final savedPlaces = List<Map<String, dynamic>>.from(data['places']);
        
        // Check if this place already exists (compare coordinates with small tolerance)
        const tolerance = 0.0001; // About 11 meters
        bool placeExists = savedPlaces.any((place) {
          final savedLat = place['latitude']?.toDouble() ?? 0.0;
          final savedLng = place['longitude']?.toDouble() ?? 0.0;
          return (latitude - savedLat).abs() < tolerance && 
                 (longitude - savedLng).abs() < tolerance;
        });
        
        if (placeExists) {
          setState(() {
            _errorMessage = 'This place is already saved in My Places!';
            _isLoading = false;
          });
          _speakInstruction('This place is already saved in My Places');
          return;
        }
      }
      
      // If not already saved, proceed to save it
      final response = await http.post(
        Uri.parse('$_backendUrl/myplaces'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_name': userName,
          'user_mobile': userMobile,
          'destination_name': destinationName,
          'latitude': latitude,
          'longitude': longitude,
        }),
      );
      
      if (response.statusCode == 201) {
        setState(() {
          _errorMessage = 'Place saved to My Places!';
          _isPlaceAlreadySaved = true;
        });
        _speakInstruction('Place saved to My Places');
      } else {
        setState(() => _errorMessage = 'Failed to save place.');
        _speakInstruction('Failed to save place');
      }
    } catch (e) {
      setState(() => _errorMessage = 'Error saving place: $e');
      _speakInstruction('Error saving place');
    } finally {
      setState(() => _isLoading = false);
    }
  }


  Future<void> _checkIfPlaceAlreadySaved() async {
    final userName = UserSession.name ?? '';
    final userMobile = UserSession.mobileNumber ?? '';
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final latitude = args?['destination_latitude']?.toDouble() ?? 0.0;
    final longitude = args?['destination_longitude']?.toDouble() ?? 0.0;
    
    if (userName.isEmpty || userMobile.isEmpty || latitude == 0.0 || longitude == 0.0) {
      return;
    }
    
    try {
      final response = await http.get(
        Uri.parse('$_backendUrl/myplaces?user_name=$userName&user_mobile=$userMobile'),
      );
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final savedPlaces = List<Map<String, dynamic>>.from(data['places']);
        
        // Check if this place already exists (compare coordinates with small tolerance)
        const tolerance = 0.0001; // About 11 meters
        bool placeExists = savedPlaces.any((place) {
          final savedLat = place['latitude']?.toDouble() ?? 0.0;
          final savedLng = place['longitude']?.toDouble() ?? 0.0;
          return (latitude - savedLat).abs() < tolerance && 
                 (longitude - savedLng).abs() < tolerance;
        });
        
        setState(() {
          _isPlaceAlreadySaved = placeExists;
        });
      }
    } catch (e) {
      developer.log('Error checking if place is saved: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      developer.log('Navigation args received: $args');
      _fetchNavigationRoute(args);
    } else {
      setState(() {
        _errorMessage = 'Navigation arguments missing';
        _isLoading = false;
        _isNavigating = false;
      });
      _speakInstruction('Navigation arguments missing');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final originLat = args?['current_latitude']?.toDouble() ?? 0.0;
    final originLng = args?['current_longitude']?.toDouble() ?? 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Navigation'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: _isPlaceAlreadySaved ? const Icon(Icons.bookmark) : const Icon(Icons.bookmark_add),
            onPressed: (_isLoading || _isPlaceAlreadySaved) ? null : _saveCurrentPlace,
            tooltip: _isPlaceAlreadySaved ? 'Already saved in My Places' : 'Save to My Places',
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(_currentLat != 0.0 ? _currentLat : originLat, _currentLng != 0.0 ? _currentLng : originLng),
              zoom: 15.0,
            ),
            markers: _markers,
            polylines: _polylines,
            onMapCreated: (GoogleMapController controller) {
              _mapController = controller;
              developer.log('GoogleMap: Controller created');
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            mapToolbarEnabled: false,
            zoomControlsEnabled: false,
            liteModeEnabled: false,
          ),
          if (_isLoading)
            const Center(child: CircularProgressIndicator()),
          if (_errorMessage.isNotEmpty)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: Colors.black.withOpacity(0.7),
                child: Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          if (_steps.isNotEmpty)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Route Details',
                          style: theme.textTheme.titleLarge,
                          textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      if (_totalDistance.isNotEmpty && _totalDuration.isNotEmpty)
                        Column(
                          children: [
                            Text('Total Distance: $_totalDistance',
                                style: theme.textTheme.bodyMedium,
                                textAlign: TextAlign.center),
                            Text('(${_convertDistanceToKilometers(_totalDistance)})',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: theme.textTheme.bodySmall?.color?.withOpacity(0.8),
                                ),
                                textAlign: TextAlign.center),
                            if (_currentLat != 0.0 && _currentLng != 0.0 && args != null)
                              Builder(
                                builder: (context) {
                                  final destLat = args['destination_latitude']?.toDouble() ?? 0.0;
                                  final destLng = args['destination_longitude']?.toDouble() ?? 0.0;
                                  if (destLat != 0.0 && destLng != 0.0) {
                                    final directDistance = _calculateDistance(_currentLat, _currentLng, destLat, destLng);
                                    final distanceKm = (directDistance / 1000).toStringAsFixed(2);
                                    return GestureDetector(
                                      onTap: () {
                                        _speakInstruction('You are currently $distanceKm kilometers away from your destination.');
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                                        decoration: BoxDecoration(
                                          color: Colors.blue.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: Colors.blue.withOpacity(0.3)),
                                        ),
                                        child: Text('Current Distance: $distanceKm km (tap to hear)',
                                            style: theme.textTheme.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: Colors.blue,
                                            ),
                                            textAlign: TextAlign.center),
                                      ),
                                    );
                                  }
                                  return const SizedBox.shrink();
                                },
                              ),
                            Text('Duration: $_totalDuration',
                                style: theme.textTheme.bodyMedium,
                                textAlign: TextAlign.center),
                          ],
                        ),
                      const SizedBox(height: 8),
                      Text(
                        _steps[_currentStepIndex]['instruction'] ?? '',
                        style: theme.textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _ttsTimer?.cancel();
    _progressTimer?.cancel();
    _tts.stop();
    _mapController?.dispose();
    developer.log('NavigationSDKScreen disposed');
    super.dispose();
  }
}