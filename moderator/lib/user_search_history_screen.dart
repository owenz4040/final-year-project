// Import necessary packages for UI, HTTP requests, and data handling
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;    // HTTP client for API requests
import 'dart:convert';                      // JSON encoding/decoding utilities
import 'app_config.dart';                   // Application configuration settings

/// User search history screen that displays all search queries made by a specific user
/// Provides filtering and search capabilities to analyze user search patterns
/// Fetches search history data from the backend API with time-based filtering
class UserSearchHistoryScreen extends StatefulWidget {
  // User identification information for search history lookup
  final String userName;                    // Display name of the user
  final String userMobile;                  // Mobile number for API identification

  const UserSearchHistoryScreen({
    Key? key,
    required this.userName,                 // Required user name parameter
    required this.userMobile,               // Required mobile number parameter
  }) : super(key: key);

  @override
  State<UserSearchHistoryScreen> createState() => _UserSearchHistoryScreenState();
}

/// State class managing search history data with filtering and search capabilities
class _UserSearchHistoryScreenState extends State<UserSearchHistoryScreen> {
  // Complete search history list from the API
  List<Map<String, dynamic>> searchHistory = [];
  
  // Filtered search history based on current search query and time filter
  List<Map<String, dynamic>> filteredHistory = [];
  
  // Loading state for API requests
  bool isLoading = true;
  
  // Error message storage for API failures
  String? error;
  
  // Current search query for filtering search history
  String searchQuery = '';
  
  // Currently selected time-based filter
  String selectedFilter = 'All';

  // Available time-based filter options for search history
  final List<String> filterOptions = ['All', 'Today', 'This Week', 'This Month'];

  @override
  void initState() {
    super.initState();
    // Load user's search history when screen initializes
    _loadSearchHistory();
  }

  /// Fetches the user's search history from the backend API
  /// Uses user name and mobile number for identification
  Future<void> _loadSearchHistory() async {
    try {
      // Set loading state and clear any previous errors
      setState(() {
        isLoading = true;
        error = null;
      });

      // Make HTTP GET request to fetch user's search history
      final response = await http.get(
        Uri.parse(
          '${AppConfig.backendBaseUrl}/admin/user/search_history?name=${widget.userName}&mobile_number=${widget.userMobile}',
        ),
      );

      // Check if the request was successful (status code 200)
      if (response.statusCode == 200) {
        // Parse the JSON response
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          setState(() {
            searchHistory = List<Map<String, dynamic>>.from(data['search_history']);
            filteredHistory = List.from(searchHistory);
            isLoading = false;
          });
        } else {
          setState(() {
            error = 'Failed to load search history';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          error = 'Failed to load search history: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error loading search history: $e';
        isLoading = false;
      });
    }
  }

  void _filterHistory() {
    setState(() {
      filteredHistory = searchHistory.where((search) {
        // Apply search query filter
        final query = search['query']?.toString().toLowerCase() ?? '';
        if (searchQuery.isNotEmpty && !query.contains(searchQuery.toLowerCase())) {
          return false;
        }

        // Apply date filter
        if (selectedFilter != 'All') {
          final timestamp = search['timestamp'];
          if (timestamp == null) return false;

          try {
            final searchDate = DateTime.parse(timestamp);
            final now = DateTime.now();

            switch (selectedFilter) {
              case 'Today':
                return searchDate.year == now.year &&
                    searchDate.month == now.month &&
                    searchDate.day == now.day;
              case 'This Week':
                final weekAgo = now.subtract(const Duration(days: 7));
                return searchDate.isAfter(weekAgo);
              case 'This Month':
                return searchDate.year == now.year && searchDate.month == now.month;
              default:
                return true;
            }
          } catch (e) {
            // If date parsing fails, skip this filter
            return true;
          }
        }

        return true;
      }).toList();
    });
  }

  String _parseTimestamp(dynamic timestamp) {
    try {
      if (timestamp is String) {
        try {
          final date = DateTime.parse(timestamp);
          return date.toString();
        } catch (e) {
          // If parsing fails, return the original string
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
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.userName}\'s Search History',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'View search activity',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
          ],
        ),
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh_rounded,
              color: colorScheme.primary,
            ),
            onPressed: _loadSearchHistory,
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
                        Icons.search_off_rounded,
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
                        onPressed: _loadSearchHistory,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Container(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      // Stats Cards
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              icon: Icons.search_rounded,
                              title: 'Total Searches',
                              value: searchHistory.length.toString(),
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatCard(
                              icon: Icons.filter_list_rounded,
                              title: 'Filtered Results',
                              value: filteredHistory.length.toString(),
                              color: colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Filters Section
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: colorScheme.outline.withOpacity(0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Filters',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    onChanged: (value) {
                                      setState(() {
                                        searchQuery = value;
                                      });
                                      _filterHistory();
                                    },
                                    decoration: InputDecoration(
                                      hintText: 'Search queries...',
                                      prefixIcon: const Icon(Icons.search_rounded),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    value: selectedFilter,
                                    decoration: InputDecoration(
                                      labelText: 'Time Filter',
                                      prefixIcon: const Icon(Icons.schedule_rounded),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    items: filterOptions.map((option) {
                                      return DropdownMenuItem(
                                        value: option,
                                        child: Text(option),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        selectedFilter = value!;
                                      });
                                      _filterHistory();
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Search History List
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: _buildSearchHistoryList(),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchHistoryList() {
    final colorScheme = Theme.of(context).colorScheme;
    
    if (filteredHistory.isEmpty) {
      return Center(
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
              'Try adjusting your filters or check back later',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant.withOpacity(0.7),
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredHistory.length,
      itemBuilder: (context, index) {
        final search = filteredHistory[index];
        return _buildSearchCard(search);
      },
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
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.search_rounded,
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
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Search: ${search['query']}'),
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
} 