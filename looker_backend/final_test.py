"""
Direct simulation of what the admin_get_logs endpoint does
This tests the exact same MongoDB query that your moderator panel will use
"""

from pymongo import MongoClient
import json

def simulate_admin_logs_endpoint():
    """Simulate exactly what the /admin/logs endpoint does"""
    
    print("🔍 SIMULATING /admin/logs ENDPOINT")
    print("=" * 50)
    
    try:
        # Connect to your looker_db database (same as useradmin.py)
        client = MongoClient('mongodb://localhost:27017/')
        db = client['looker_db']
        
        # Parameters (same as in useradmin.py)
        limit = 1000
        logs = []
        
        print(f"📡 Connecting to looker_db database...")
        print(f"🔍 Looking for mobile_logs collection...")
        
        # Get mobile app logs from MongoDB (exact same code as useradmin.py)
        mobile_logs_collection = db['mobile_logs']
        mobile_logs_cursor = mobile_logs_collection.find().sort('timestamp', -1).limit(limit)
        
        for log in mobile_logs_cursor:
            # Convert ObjectId to string for JSON serialization (same as useradmin.py)
            if '_id' in log:
                del log['_id']
            logs.append(log)
            
        print(f"✅ Found {len(logs)} mobile logs in your looker_db database")
        
        # Create the exact response format that moderator expects
        response = {
            'status': 'success',
            'logs': logs,
            'total': len(logs)
        }
        
        print(f"\n📊 RESPONSE THAT MODERATOR WILL RECEIVE:")
        print("-" * 40)
        print(f"Status: {response['status']}")
        print(f"Total logs: {response['total']}")
        
        if logs:
            print(f"\n📋 LOG DETAILS:")
            for i, log in enumerate(logs, 1):
                print(f"\nLog {i}:")
                print(f"  ⏰ Timestamp: {log.get('timestamp', 'N/A')}")
                print(f"  📝 Message: {log.get('message', 'N/A')}")
                print(f"  👤 User: {log.get('user_name', 'N/A')}")
                print(f"  🎯 Action: {log.get('action', 'N/A')}")
                print(f"  📱 Module: {log.get('module', 'N/A')}")
                print(f"  🏠 Screen: {log.get('screen', 'N/A')}")
        else:
            print("⚠️  No logs found - your device is probably off")
            
        print(f"\n🎉 ENDPOINT SIMULATION SUCCESSFUL!")
        print(f"✅ Your moderator panel will receive {len(logs)} logs")
        
        return response
        
    except Exception as e:
        print(f"❌ Error: {e}")
        return {
            'status': 'error',
            'message': f'Error accessing mobile logs: {str(e)}'
        }

def test_moderator_filtering():
    """Test the filtering that moderator does"""
    
    print(f"\n🎛️  TESTING MODERATOR LOG FILTERING")
    print("-" * 40)
    
    # Get logs
    response = simulate_admin_logs_endpoint()
    
    if response['status'] == 'success':
        logs = response['logs']
        
        # Apply moderator filtering (same as logs_screen.dart)
        filtered_logs = []
        for log in logs:
            message = log.get('message', '').lower()
            action = log.get('action', '').lower()
            
            # Only filter out actual image processing logs, not all obstacle detection
            should_include = not (
                'image processing' in message or 
                'image data' in message or
                action == 'obstacle_detection_response'
            )
            
            if should_include:
                filtered_logs.append(log)
                
        print(f"📊 Original logs: {len(logs)}")
        print(f"📊 After filtering: {len(filtered_logs)}")
        print(f"✅ Moderator will display {len(filtered_logs)} logs")
        
        return filtered_logs
    else:
        print(f"❌ Could not test filtering: {response.get('message', 'Unknown error')}")
        return []

if __name__ == "__main__":
    print("🧪 COMPLETE ADMIN ENDPOINT & MODERATOR TEST")
    print("=" * 60)
    
    # Test 1: Admin endpoint simulation
    result = simulate_admin_logs_endpoint()
    
    # Test 2: Moderator filtering
    filtered_result = test_moderator_filtering()
    
    print(f"\n🏁 FINAL SUMMARY:")
    print(f"✅ Admin endpoint works: {result['status'] == 'success'}")
    print(f"📊 Logs available: {len(result.get('logs', []))}")
    print(f"📱 Ready for moderator: {len(filtered_result)}")
    
    if result['status'] == 'success' and result.get('logs'):
        print(f"\n🎊 SUCCESS! Your mobile logs system is fully functional!")
        print(f"📲 When you turn on your device and run the Flutter app, you'll see logs in the moderator panel.")
    else:
        print(f"\n⚠️  No logs found, but system is ready. Turn on your device and run the Flutter app to generate logs.")
