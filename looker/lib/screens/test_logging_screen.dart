
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../services/logging_service.dart';

/// Stateful widget for testing and validating logging service functionality
/// 
/// Provides a comprehensive interface for testing all aspects of the
/// centralized logging system used throughout the Looker application.
class TestLoggingScreen extends StatefulWidget {
  const TestLoggingScreen({super.key});

  @override
  State<TestLoggingScreen> createState() => _TestLoggingScreenState();
}

/// State management for logging service testing and validation
class _TestLoggingScreenState extends State<TestLoggingScreen> {
  // Status message for displaying test results and feedback
  String _status = 'Ready to test logging';

  /// Build the testing interface with comprehensive logging test options
  /// 
  /// Provides buttons for testing all major logging categories including
  /// user actions, authentication, search, navigation, and system events.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Logging Test'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status display for test results and feedback
            Text(
              _status,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            
            // Test buttons for different logging categories
            ElevatedButton(
              onPressed: _testUserAction,
              child: const Text('Test User Action Log'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testAuth,
              child: const Text('Test Authentication Log'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testSearch,
              child: const Text('Test Search Log'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testNavigation,
              child: const Text('Test Navigation Log'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testFeature,
              child: const Text('Test Feature Usage Log'),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _testError,
              child: const Text('Test Error Log'),
            ),
            const SizedBox(height: 20),
            Text(
              'Backend IP: ${dotenv.env['BACKEND_IP']}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Text(
              'Backend Port: ${dotenv.env['BACKEND_PORT']}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  void _testUserAction() async {
    setState(() => _status = 'Sending user action log...');
    
    await LoggingService.logUserAction(
      action: 'test_user_action',
      message: 'Testing user action logging from Flutter app',
      metadata: {
        'test_type': 'manual_test',
        'timestamp': DateTime.now().toIso8601String(),
      },
      screen: 'TestLoggingScreen',
    );
    
    setState(() => _status = 'User action log sent!');
  }

  void _testAuth() async {
    setState(() => _status = 'Sending authentication log...');
    
    await LoggingService.logAuth(
      authType: 'test_login',
      successful: true,
      authMethod: 'manual_test',
    );
    
    setState(() => _status = 'Authentication log sent!');
  }

  void _testSearch() async {
    setState(() => _status = 'Sending search log...');
    
    await LoggingService.logSearch(
      query: 'Test Coffee Shop',
      resultCount: 5,
      location: 'Test Location',
      successful: true,
    );
    
    setState(() => _status = 'Search log sent!');
  }

  void _testNavigation() async {
    setState(() => _status = 'Sending navigation log...');
    
    await LoggingService.logNavigation(
      from: 'TestLoggingScreen',
      to: 'SearchScreen',
      destination: 'Test Destination',
      routeData: {
        'test_param': 'test_value',
        'latitude': 12.345,
        'longitude': 67.890,
      },
    );
    
    setState(() => _status = 'Navigation log sent!');
  }

  void _testFeature() async {
    setState(() => _status = 'Sending feature usage log...');
    
    await LoggingService.logFeatureUsage(
      feature: 'test_feature',
      action: 'test_action',
      featureData: {
        'test_data': 'test_value',
        'feature_count': 1,
      },
    );
    
    setState(() => _status = 'Feature usage log sent!');
  }

  void _testError() async {
    setState(() => _status = 'Sending error log...');
    
    await LoggingService.logError(
      error: 'Test error from Flutter app',
      context: 'TestLoggingScreen.testError',
      additionalData: {
        'error_type': 'test_error',
        'severity': 'low',
      },
    );
    
    setState(() => _status = 'Error log sent!');
  }
}
