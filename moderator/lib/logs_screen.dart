// Import necessary packages for HTTP requests, UI components, and data handling
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;    // HTTP client for API requests
import 'dart:convert';                      // JSON encoding/decoding utilities
import 'app_config.dart';                   // Application configuration settings

/// System logs screen that displays and manages application logs
/// Provides filtering, searching, and viewing capabilities for system activity
/// Fetches log data from MongoDB mobile_logs collection via admin API
class LogsScreen extends StatefulWidget {
  const LogsScreen({Key? key}) : super(key: key);

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

/// State class managing log data, filtering, and search functionality
class _LogsScreenState extends State<LogsScreen> {
  // Complete list of logs fetched from the API
  List<Map<String, dynamic>> logs = [];
  
  // Filtered logs based on current search and filter criteria
  List<Map<String, dynamic>> filteredLogs = [];
  
  // Loading state for API requests
  bool isLoading = true;
  
  // Error message storage for API failures
  String? error;
  
  // Current search query entered by the user
  String searchQuery = '';
  
  // Currently selected time-based filter (All, Today, This Week, etc.)
  String selectedFilter = 'All';
  
  // Currently selected log type filter (All, User Login, Search, etc.)
  String selectedLogType = 'All';

  // Available time-based filter options for logs
  final List<String> filterOptions = ['All', 'Today', 'This Week', 'This Month'];
  
  // Available log type categories for filtering
  final List<String> logTypeOptions = [
    'All',                    // Show all log types
    'User Login',            // Login/authentication events
    'User Registration',     // New user registration events
    'Navigation',            // App navigation tracking
    'Search',                // Search queries and results
    'Location Update',       // GPS/location tracking events
    'System Error',          // Error and exception logs
  ];

  @override
  void initState() {
    super.initState();
    // Load logs data when the screen is first created
    _loadLogs();
  }

  /// Fetches log data from the backend API (MongoDB mobile_logs collection)
  /// Handles loading states and error conditions
  Future<void> _loadLogs() async {
    try {
      // Set loading state and clear any previous errors
      setState(() {
        isLoading = true;
        error = null;
      });

      // Get logs from admin/logs endpoint which fetches from MongoDB mobile_logs collection
      final response = await http.get(
        Uri.parse('${AppConfig.backendBaseUrl}/admin/logs'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          final allLogs = List<Map<String, dynamic>>.from(data['logs']);
          
          // Filter out image detection logs as requested, but keep other logs
          final filteredLogs = allLogs.where((log) {
            final message = log['message']?.toString().toLowerCase() ?? '';
            final action = log['action']?.toString().toLowerCase() ?? '';
            
            // Only filter out actual image processing logs, not all obstacle detection
            return !(message.contains('image processing') || 
                     message.contains('image data') ||
                     action == 'obstacle_detection_response');
          }).toList();

          setState(() {
            logs = filteredLogs;
            this.filteredLogs = List.from(filteredLogs);
            isLoading = false;
          });
        } else {
          setState(() {
            error = 'Failed to load logs: ${data['message'] ?? 'Unknown error'}';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          error = 'Failed to load logs: ${response.statusCode}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error loading logs: $e';
        isLoading = false;
      });
    }
  }

  void _filterLogs() {
    setState(() {
      filteredLogs = logs.where((log) {
        // Apply search query filter
        final message = log['message']?.toString().toLowerCase() ?? '';
        final user = log['user']?.toString().toLowerCase() ?? '';
        if (searchQuery.isNotEmpty && 
            !message.contains(searchQuery.toLowerCase()) &&
            !user.contains(searchQuery.toLowerCase())) {
          return false;
        }

        // Apply log type filter
        if (selectedLogType != 'All') {
          final logType = _getLogType(log);
          if (logType != selectedLogType) {
            return false;
          }
        }

        // Apply date filter
        if (selectedFilter != 'All') {
          final timestamp = log['timestamp'];
          if (timestamp == null) return false;

          final logDate = DateTime.parse(timestamp);
          final now = DateTime.now();

          switch (selectedFilter) {
            case 'Today':
              return logDate.year == now.year &&
                  logDate.month == now.month &&
                  logDate.day == now.day;
            case 'This Week':
              final weekAgo = now.subtract(const Duration(days: 7));
              return logDate.isAfter(weekAgo);
            case 'This Month':
              return logDate.year == now.year && logDate.month == now.month;
            default:
              return true;
          }
        }

        return true;
      }).toList();
    });
  }

  String _getLogType(Map<String, dynamic> log) {
    final message = log['message']?.toString().toLowerCase() ?? '';
    
    if (message.contains('login')) return 'User Login';
    if (message.contains('register')) return 'User Registration';
    if (message.contains('navigate') || message.contains('navigation')) return 'Navigation';
    if (message.contains('search')) return 'Search';
    if (message.contains('location')) return 'Location Update';
    if (message.contains('error')) return 'System Error';
    
    return 'Other';
  }

  Color _getLogTypeColor(String logType) {
    switch (logType) {
      case 'User Login':
        return Colors.green;
      case 'User Registration':
        return Colors.blue;
      case 'Navigation':
        return Colors.orange;
      case 'Search':
        return Colors.purple;
      case 'Location Update':
        return Colors.teal;
      case 'System Error':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getLogTypeIcon(String logType) {
    switch (logType) {
      case 'User Login':
        return Icons.login_rounded;
      case 'User Registration':
        return Icons.person_add_rounded;
      case 'Navigation':
        return Icons.navigation_rounded;
      case 'Search':
        return Icons.search_rounded;
      case 'Location Update':
        return Icons.location_on_rounded;
      case 'System Error':
        return Icons.error_rounded;
      default:
        return Icons.info_rounded;
    }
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
    
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'System Logs',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Monitor and analyze system activity',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (logs.isNotEmpty) ...[
                    ElevatedButton.icon(
                      onPressed: _showDeleteAllConfirmation,
                      icon: const Icon(Icons.delete_sweep_rounded),
                      label: const Text('Delete All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade400,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  ElevatedButton.icon(
                    onPressed: _loadLogs,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Refresh'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          const SizedBox(height: 32),
          
          // Stats Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  icon: Icons.analytics_rounded,
                  title: 'Total Logs',
                  value: logs.length.toString(),
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.filter_list_rounded,
                  title: 'Filtered Logs',
                  value: filteredLogs.length.toString(),
                  color: colorScheme.secondary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildStatCard(
                  icon: Icons.error_outline_rounded,
                  title: 'Errors',
                  value: logs.where((log) => _getLogType(log) == 'System Error').length.toString(),
                  color: colorScheme.error,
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
                          searchQuery = value;
                          _filterLogs();
                        },
                        decoration: InputDecoration(
                          hintText: 'Search logs...',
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
                            _filterLogs();
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: selectedLogType,
                        decoration: InputDecoration(
                          labelText: 'Log Type',
                          prefixIcon: const Icon(Icons.category_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        items: logTypeOptions.map((option) {
                          return DropdownMenuItem(
                            value: option,
                            child: Text(option),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedLogType = value!;
                            _filterLogs();
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Logs List
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _buildLogsList(),
            ),
          ),
        ],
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

  Widget _buildLogsList() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }
    
    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              error!,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadLogs,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    
    if (filteredLogs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.analytics_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No logs found',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters or refresh the data',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.7),
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filteredLogs.length,
      itemBuilder: (context, index) {
        final log = filteredLogs[index];
        return _buildLogCard(log);
      },
    );
  }

  Widget _buildLogCard(Map<String, dynamic> log) {
    final colorScheme = Theme.of(context).colorScheme;
    final logType = _getLogType(log);
    final logColor = _getLogTypeColor(logType);
    final logIcon = _getLogTypeIcon(logType);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: logColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  logIcon,
                  color: logColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            log['message'] ?? 'No message',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: logColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            logType,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: logColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (log['user_name'] != null || log['user'] != null) ...[
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: colorScheme.onSurface.withOpacity(0.6),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'User: ${log['user_name'] ?? log['user'] ?? 'Unknown'}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                    ],
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 14,
                          color: colorScheme.onSurface.withOpacity(0.6),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _parseTimestamp(log['timestamp']),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ),
                        // Delete button for individual log
                        IconButton(
                          onPressed: () => _showDeleteConfirmation([log['timestamp']]),
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.red.shade400,
                            size: 18,
                          ),
                          tooltip: 'Delete this log',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 32,
                            minHeight: 32,
                          ),
                        ),
                      ],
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

  Future<void> _showDeleteConfirmation(List<String> logTimestamps) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Logs'),
          content: Text(
            logTimestamps.length == 1
                ? 'Are you sure you want to delete this log?'
                : 'Are you sure you want to delete ${logTimestamps.length} logs?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true) {
      await _deleteLogs(logTimestamps);
    }
  }

  Future<void> _showDeleteAllConfirmation() async {
    final shouldDeleteAll = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete All Logs'),
          content: Text(
            'Are you sure you want to delete all ${logs.length} logs? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Delete All'),
            ),
          ],
        );
      },
    );

    if (shouldDeleteAll == true) {
      await _deleteAllLogs();
    }
  }

  Future<void> _deleteLogs(List<String> logTimestamps) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.backendBaseUrl}/admin/logs'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'log_ids': logTimestamps}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['message'] ?? 'Logs deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _loadLogs(); // Refresh the logs
        } else {
          throw Exception(data['message'] ?? 'Failed to delete logs');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting logs: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _deleteAllLogs() async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.backendBaseUrl}/admin/logs'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(data['message'] ?? 'All logs deleted successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _loadLogs(); // Refresh the logs
        } else {
          throw Exception(data['message'] ?? 'Failed to delete all logs');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting all logs: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
} 