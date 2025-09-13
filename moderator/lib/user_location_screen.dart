// Import necessary packages for UI, HTTP requests, maps, and data handling
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;    // HTTP client for API requests
import 'dart:convert';                      // JSON encoding/decoding utilities
import 'app_config.dart';                   // Application configuration settings
import 'package:google_maps_flutter/google_maps_flutter.dart'; // Google Maps integration

/// User location tracking screen that displays the user's last known location
/// Features an interactive Google Maps view with location markers and details
/// Fetches real-time location data from the backend API
class UserLocationScreen extends StatefulWidget {
  // User identification information for location lookup
  final String userName;                    // Display name of the user
  final String userMobile;                  // Mobile number for API identification

  const UserLocationScreen({
    Key? key,
    required this.userName,                 // Required user name parameter
    required this.userMobile,               // Required mobile number parameter
  }) : super(key: key);

  @override
  State<UserLocationScreen> createState() => _UserLocationScreenState();
}

/// State class managing location data and Google Maps integration
class _UserLocationScreenState extends State<UserLocationScreen> {
  // Store the user's last known location data from the API
  Map<String, dynamic>? lastLocation;
  
  // Loading state for API requests
  bool isLoading = true;
  
  // Error message storage for API failures
  String? error;

  @override
  void initState() {
    super.initState();
    // Load the user's last location when screen initializes
    _loadLastLocation();
  }

  /// Fetches the user's most recent location data from the backend API
  /// Uses user name and mobile number for identification
  Future<void> _loadLastLocation() async {
    try {
      // Set loading state and clear any previous errors
      setState(() {
        isLoading = true;
        error = null;
      });

      // Make HTTP GET request to fetch last location data
      final response = await http.get(
        Uri.parse(
          '${AppConfig.backendBaseUrl}/admin/user/last_location?name=${widget.userName}&mobile_number=${widget.userMobile}',
        ),
      );

      // Check if the request was successful (status code 200)
      if (response.statusCode == 200) {
        // Parse the JSON response
        final data = json.decode(response.body);
        
        // Verify API response indicates success and contains location data
        if (data['status'] == 'success' && data['last_location'] != null) {
          setState(() {
            // Store the location data for map display
            lastLocation = data['last_location'];
            isLoading = false;           // Stop loading indicator
          });
        } else {
          setState(() {
            error = 'No location found for this user';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          error = 'Failed to load location: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error loading location: $e';
        isLoading = false;
      });
    }
  }

  String _parseTimestamp(dynamic timestamp) {
    try {
      if (timestamp is String) {
        try {
          final date = DateTime.parse(timestamp);
          return date.toString();
        } catch (e) {
          return timestamp;
        }
      }
      return timestamp.toString();
    } catch (e) {
      return 'Invalid date: $timestamp';
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.userName}\'s Location',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            Text(
              'Last known position • Real-time tracking',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E293B).withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Color(0xFF475569),
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF43E97B),
                  const Color(0xFF38D9A9),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF43E97B).withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(
                Icons.refresh_rounded,
                color: Colors.white,
              ),
              onPressed: _loadLastLocation,
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_off_rounded,
                        size: 64,
                        color: colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        error!,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _loadLastLocation,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : lastLocation == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.location_off_rounded,
                            size: 64,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No location data available',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Location data will appear here when available',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  : (lastLocation!['latitude'] == null || lastLocation!['longitude'] == null)
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 64,
                                color: colorScheme.error,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Location data is incomplete or invalid.',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: colorScheme.error,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Please check the backend data or try again later.',
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.error.withOpacity(0.7),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(12), // Reduced from 16
                          child: Column(
                            children: [
                              // Compact Location info card
                              Container(
                                margin: const EdgeInsets.all(1),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white,
                                      const Color(0xFFFBFBFB),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20), // Reduced from 24
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF1E293B).withOpacity(0.06), // Reduced opacity
                                      blurRadius: 16, // Reduced from 20
                                      offset: const Offset(0, 4), // Reduced from 8
                                    ),
                                  ],
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0).withOpacity(0.6),
                                    width: 1,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(16), // Reduced from 24
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8), // Reduced from 12
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  const Color(0xFF667EEA),
                                                  const Color(0xFF764BA2),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(12), // Reduced from 16
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFF667EEA).withOpacity(0.2), // Reduced opacity
                                                  blurRadius: 8, // Reduced from 12
                                                  offset: const Offset(0, 2), // Reduced from 4
                                                ),
                                              ],
                                            ),
                                            child: Icon(
                                              Icons.location_on_rounded,
                                              color: Colors.white,
                                              size: 20, // Reduced from 24
                                            ),
                                          ),
                                          const SizedBox(width: 12), // Reduced from 16
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Location Data',
                                                  style: Theme.of(context).textTheme.titleMedium?.copyWith( // Changed from titleLarge
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(0xFF1E293B),
                                                  ),
                                                ),
                                                Text(
                                                  'GPS coordinates with timestamp',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    color: const Color(0xFF64748B),
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12), // Reduced from 12
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildLocationInfo(
                                              'Latitude',
                                              '${lastLocation!['latitude']}',
                                              Icons.explore_rounded,
                                              colorScheme.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 8), // Reduced from 12
                                          Expanded(
                                            child: _buildLocationInfo(
                                              'Longitude',
                                              '${lastLocation!['longitude']}',
                                              Icons.explore_rounded,
                                              colorScheme.secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (lastLocation!['timestamp'] != null) ...[
                                        const SizedBox(height: 8), // Reduced from 12
                                        _buildLocationInfo(
                                          'Last Updated',
                                          _parseTimestamp(lastLocation!['timestamp']),
                                          Icons.schedule_rounded,
                                          colorScheme.tertiary,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8), // Reduced from 16
                              // Google Maps - Now takes remaining space efficiently
                              Flexible( // Changed from Expanded
                                flex: 2, // Give the map 2x space relative to info card
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: colorScheme.outline.withOpacity(0.2),
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: GoogleMap(
                                      initialCameraPosition: CameraPosition(
                                        target: LatLng(
                                          lastLocation!['latitude'].toDouble(),
                                          lastLocation!['longitude'].toDouble(),
                                        ),
                                        zoom: 15,
                                      ),
                                      markers: {
                                        Marker(
                                          markerId: const MarkerId('user_location'),
                                          position: LatLng(
                                            lastLocation!['latitude'].toDouble(),
                                            lastLocation!['longitude'].toDouble(),
                                          ),
                                          infoWindow: const InfoWindow(
                                            title: 'User Location',
                                          ),
                                        ),
                                      },
                                      mapType: MapType.normal,
                                      myLocationButtonEnabled: false,
                                      zoomControlsEnabled: true,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
    );
  }

  Widget _buildLocationInfo(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12), // Reduced from 20
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFF8FAFC),
            const Color(0xFFF1F5F9),
          ],
        ),
        borderRadius: BorderRadius.circular(12), // Reduced from 16
        border: Border.all(
          color: const Color(0xFFE2E8F0).withOpacity(0.8),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.03), // Reduced opacity
            blurRadius: 4, // Reduced from 8
            offset: const Offset(0, 1), // Reduced from 2
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6), // Reduced from 8
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8), // Reduced from 10
                  border: Border.all(
                    color: color.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 14, // Reduced from 16
                  color: color,
                ),
              ),
              const SizedBox(width: 8), // Reduced from 12
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith( // Changed from bodyMedium
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2, // Reduced from 0.3
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8), // Reduced from 12
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith( // Changed from titleMedium
              fontWeight: FontWeight.w600, // Reduced from w700
              color: const Color(0xFF1E293B),
              letterSpacing: 0.1, // Reduced from 0.2
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
} 