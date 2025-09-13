"""
Test script to create realistic mobile logs with user information
"""

from pymongo import MongoClient
from datetime import datetime
import json

def create_test_mobile_logs():
    """Create test mobile logs that show proper user names and actions"""
    
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    mobile_logs_collection = db['mobile_logs']
    
    # Clear existing test logs
    mobile_logs_collection.delete_many({'user_name': {'$regex': 'test_user'}})
    
    # Create realistic test logs
    test_logs = [
        {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': 'login successful for user Colin Smith',
            'module': 'mobile_app',
            'function': 'login',
            'line': 0,
            'user_name': 'Colin Smith',
            'user_id': '+254712345678',
            'ip_address': '192.168.1.100',
            'action': 'login',
            'endpoint': '/logs/mobile',
            'status_code': 200,
            'log_type': 'authentication',
            'device_info': 'Samsung Galaxy S21 (Android 13)',
            'app_version': '1.0.0',
            'screen': 'LoginScreen',
            'metadata': {
                'auth_type': 'login',
                'successful': True,
                'auth_method': 'manual'
            },
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        },
        {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': 'User searched for: Nairobi CBD',
            'module': 'mobile_app',
            'function': 'search',
            'line': 0,
            'user_name': 'Colin Smith',
            'user_id': '+254712345678',
            'ip_address': '192.168.1.100',
            'action': 'search_location',
            'endpoint': '/logs/mobile',
            'status_code': 200,
            'log_type': 'user_activity',
            'device_info': 'Samsung Galaxy S21 (Android 13)',
            'app_version': '1.0.0',
            'screen': 'SearchScreen',
            'metadata': {
                'search_query': 'Nairobi CBD',
                'search_type': 'location'
            },
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        },
        {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': 'User navigated from SearchScreen to NavigationScreen',
            'module': 'mobile_app',
            'function': 'navigation',
            'line': 0,
            'user_name': 'Colin Smith',
            'user_id': '+254712345678',
            'ip_address': '192.168.1.100',
            'action': 'screen_navigation',
            'endpoint': '/logs/mobile',
            'status_code': 200,
            'log_type': 'navigation',
            'device_info': 'Samsung Galaxy S21 (Android 13)',
            'app_version': '1.0.0',
            'screen': 'NavigationScreen',
            'metadata': {
                'from_screen': 'SearchScreen',
                'to_screen': 'NavigationScreen',
                'navigation_type': 'forward'
            },
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        }
    ]
    
    # Insert test logs
    mobile_logs_collection.insert_many(test_logs)
    
    print(f"✅ Created {len(test_logs)} realistic test mobile logs")
    print("📋 Test logs include:")
    for log in test_logs:
        print(f"  - {log['message']} (User: {log['user_name']})")
    
    # Show total count
    total_count = mobile_logs_collection.count_documents({})
    print(f"\n📊 Total mobile logs in database: {total_count}")

if __name__ == "__main__":
    print("🧪 CREATING REALISTIC TEST MOBILE LOGS")
    print("=" * 50)
    create_test_mobile_logs()
    print("\n🎉 Test logs created! Now you can test the moderator panel.")
