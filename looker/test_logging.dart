import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

void main() async {
  // Load environment variables
  await dotenv.load(fileName: ".env");
  
  final backendIp = dotenv.env['BACKEND_IP'];
  final backendPort = dotenv.env['BACKEND_PORT'];
  
  print('Backend IP: $backendIp');
  print('Backend Port: $backendPort');
  
  if (backendIp == null || backendPort == null) {
    print('ERROR: Backend configuration not found in .env file');
    return;
  }

  final url = 'http://$backendIp:$backendPort/logs/mobile';
  print('Testing mobile logging endpoint: $url');

  final logData = {
    'action': 'test_login',
    'message': 'User attempted login from Flutter app',
    'log_type': 'authentication',
    'timestamp': DateTime.now().toIso8601String(),
    'user_id': 'test_user_123',
    'user_name': 'Test User',
    'device_info': 'Test Device (Flutter Test)',
    'app_version': '1.0.0 (1)',
    'screen': 'LoginScreen',
    'metadata': {
      'auth_method': 'manual',
      'successful': true,
    },
  };

  try {
    final response = await http.post(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
      },
      body: json.encode(logData),
    ).timeout(const Duration(seconds: 5));

    print('Response Status: ${response.statusCode}');
    print('Response Body: ${response.body}');
    
    if (response.statusCode == 200) {
      print('✅ Mobile logging test SUCCESSFUL!');
    } else {
      print('❌ Mobile logging test FAILED!');
    }
  } catch (e) {
    print('❌ Error testing mobile logging: $e');
  }
  
  // Test if the log appears in admin logs
  print('\nTesting admin logs endpoint...');
  try {
    final adminResponse = await http.get(
      Uri.parse('http://$backendIp:$backendPort/admin/logs'),
    );
    
    if (adminResponse.statusCode == 200) {
      final data = json.decode(adminResponse.body);
      print('Total logs in system: ${data['total_count']}');
      
      // Look for our test log
      final logs = data['logs'] as List;
      final testLog = logs.where((log) => 
        log['action'] == 'test_login' && 
        log['user_name'] == 'Test User'
      ).toList();
      
      if (testLog.isNotEmpty) {
        print('✅ Test log found in admin logs!');
        print('Log details: ${testLog.first}');
      } else {
        print('❌ Test log NOT found in admin logs');
      }
    }
  } catch (e) {
    print('❌ Error checking admin logs: $e');
  }
}
