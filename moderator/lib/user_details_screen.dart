// Import necessary packages for UI, HTTP requests, and data handling
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;    // HTTP client for API requests
import 'dart:convert';                      // JSON encoding/decoding utilities
import 'dart:typed_data';                   // For handling binary data (Uint8List)
import 'app_config.dart';                   // Application configuration settings

/// Detailed user information screen with tabbed navigation
/// Displays comprehensive user data including locations, saved places, and search history
/// Provides a modern interface with profile picture and organized data sections
class UserDetailsScreen extends StatefulWidget {
  // User identification information passed from the parent screen
  final String userName;                    // Display name of the user
  final String userMobile;                  // Mobile number for API identification

  const UserDetailsScreen({
    Key? key,
    required this.userName,                 // Required user name parameter
    required this.userMobile,               // Required mobile number parameter
  }) : super(key: key);

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

/// State class with tab controller for managing user detail sections
/// Implements SingleTickerProviderStateMixin for smooth tab animations
class _UserDetailsScreenState extends State<UserDetailsScreen>
    with SingleTickerProviderStateMixin {
  
  // Tab controller for managing the three main sections
  late TabController _tabController;
  
  // Data arrays for different user information sections
  List<Map<String, dynamic>> locations = [];      // User's location history
  List<Map<String, dynamic>> myPlaces = [];       // User's saved places
  List<Map<String, dynamic>> searchHistory = [];  // User's search queries
  
  // UI state management
  bool isLoading = true;                          // Loading indicator state
  String? error;                                  // Error message storage
  String? faceImageBase64;                        // User's profile picture (base64 encoded)

  @override
  void initState() {
    super.initState();
    // Initialize tab controller with 3 tabs (Locations, My Places, Search History)
    _tabController = TabController(length: 3, vsync: this);
    // Load all user data when screen initializes
    _loadUserData();
  }

  @override
  void dispose() {
    // Clean up tab controller to prevent memory leaks
    _tabController.dispose();
    super.dispose();
  }

  /// Parses various timestamp formats into readable date/time strings
  /// Handles different timestamp formats that might come from the API
  String _parseTimestamp(dynamic timestamp) {
    try {
      if (timestamp is String) {
        // Try different date formats that the API might use
        final formats = [
          'yyyy-MM-ddTHH:mm:ss.SSSZ',      // ISO format with milliseconds
          'yyyy-MM-ddTHH:mm:ssZ',          // ISO format without milliseconds
          'yyyy-MM-dd HH:mm:ss',
          'EEE, dd MMM yyyy HH:mm:ss zzz',
          'yyyy-MM-ddTHH:mm:ss',
        ];
        
        for (int i = 0; i < formats.length; i++) {
          try {
            final date = DateTime.parse(timestamp);
            return date.toString();
          } catch (e) {
            continue;
          }
        }
        
        // If all parsing fails, return the original string
        return timestamp;
      }
      return timestamp.toString();
    } catch (e) {
      return 'Invalid date: $timestamp';
    }
  }

  Future<void> _loadUserData() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      // Fetch user details (including face image)
      final userResponse = await http.get(
        Uri.parse('${AppConfig.backendBaseUrl}/admin/user?name=${Uri.encodeComponent(widget.userName)}'),
      );
      if (userResponse.statusCode == 200) {
        final userData = json.decode(userResponse.body);
        if (userData['status'] == 'success' && userData['user'] != null) {
          faceImageBase64 = userData['user']['face_image'];
        }
      }

      // Load locations
      final locationsResponse = await http.get(
        Uri.parse(
          '${AppConfig.backendBaseUrl}/admin/user/locations?name=${widget.userName}&mobile_number=${widget.userMobile}',
        ),
      );

      // Load my places
      final myPlacesResponse = await http.get(
        Uri.parse(
          '${AppConfig.backendBaseUrl}/admin/user/myplaces?name=${widget.userName}&mobile_number=${widget.userMobile}',
        ),
      );

      // Load search history
      final searchHistoryResponse = await http.get(
        Uri.parse(
          '${AppConfig.backendBaseUrl}/admin/user/search_history?name=${widget.userName}&mobile_number=${widget.userMobile}',
        ),
      );

      if (locationsResponse.statusCode == 200) {
        final locationsData = json.decode(locationsResponse.body);
        if (locationsData['status'] == 'success') {
          locations = List<Map<String, dynamic>>.from(locationsData['locations']);
        }
      }

      if (myPlacesResponse.statusCode == 200) {
        final myPlacesData = json.decode(myPlacesResponse.body);
        if (myPlacesData['status'] == 'success') {
          myPlaces = List<Map<String, dynamic>>.from(myPlacesData['my_places']);
        }
      }

      if (searchHistoryResponse.statusCode == 200) {
        final searchHistoryData = json.decode(searchHistoryResponse.body);
        if (searchHistoryData['status'] == 'success') {
          searchHistory = List<Map<String, dynamic>>.from(searchHistoryData['search_history']);
        }
      }

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = 'Error loading user data: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (faceImageBase64 != null && faceImageBase64!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: CircleAvatar(
                  radius: 36,
                  backgroundImage: MemoryImage(
                    _decodeBase64Image(faceImageBase64!),
                  ),
                  backgroundColor: colorScheme.primaryContainer,
                ),
              ),
            Text(
              widget.userName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              widget.userMobile,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: colorScheme.primary,
          labelColor: colorScheme.primary,
          unselectedLabelColor: colorScheme.onSurface.withOpacity(0.6),
          tabs: const [
            Tab(
              text: 'Locations',
              icon: Icon(Icons.location_on_rounded),
            ),
            Tab(
              text: 'My Places',
              icon: Icon(Icons.favorite_rounded),
            ),
            Tab(
              text: 'Search History',
              icon: Icon(Icons.search_rounded),
            ),
          ],
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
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
                        onPressed: _loadUserData,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildLocationsTab(),
                    _buildMyPlacesTab(),
                    _buildSearchHistoryTab(),
                  ],
                ),
    );
  }

  Widget _buildLocationsTab() {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_rounded,
                color: colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Location History',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${locations.length}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: locations.isEmpty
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
                          'No location history found',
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
                : ListView.builder(
                    itemCount: locations.length,
                    itemBuilder: (context, index) {
                      final location = locations[index];
                      return _buildLocationCard(location);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(Map<String, dynamic> location) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.location_on_rounded,
                  color: colorScheme.onPrimaryContainer,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${location['latitude']}, ${location['longitude']}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      location['timestamp'] != null
                          ? _parseTimestamp(location['timestamp'])
                          : 'No timestamp',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Location: ${location['latitude']}, ${location['longitude']}',
                      ),
                      backgroundColor: colorScheme.primary,
                    ),
                  );
                },
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyPlacesTab() {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.favorite_rounded,
                color: colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'My Places',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${myPlaces.length}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: myPlaces.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.favorite_border_rounded,
                          size: 64,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No saved places found',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Saved places will appear here',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: myPlaces.length,
                    itemBuilder: (context, index) {
                      final place = myPlaces[index];
                      return _buildPlaceCard(place);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceCard(Map<String, dynamic> place) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  color: colorScheme.onSecondaryContainer,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place['name'] ?? 'Unknown Place',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      place['address'] ?? 'No address',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchHistoryTab() {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.search_rounded,
                color: colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Search History',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${searchHistory.length}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: searchHistory.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off_rounded,
                          size: 64,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No search history found',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Search queries will appear here',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: searchHistory.length,
                    itemBuilder: (context, index) {
                      final search = searchHistory[index];
                      return _buildSearchCard(search);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCard(Map<String, dynamic> search) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.search_rounded,
                  color: colorScheme.onTertiaryContainer,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      search['query'] ?? 'Unknown Query',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      search['timestamp'] != null
                          ? _parseTimestamp(search['timestamp'])
                          : 'No timestamp',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper to decode base64 image
  Uint8List _decodeBase64Image(String base64String) {
    final String cleaned = base64String.contains(',') ? base64String.split(',').last : base64String;
    return base64Decode(cleaned);
  }
} 