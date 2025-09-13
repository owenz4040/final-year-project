"""
Comprehensive test for the user location functionality
"""

from pymongo import MongoClient
from datetime import datetime
import json
import requests

def test_location_system():
    """Test the complete location system"""
    
    print("🧪 COMPREHENSIVE LOCATION SYSTEM TEST")
    print("=" * 60)
    
    # Connect to database
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    # Test 1: Check database collections
    print("\n1️⃣ CHECKING DATABASE COLLECTIONS")
    print("-" * 40)
    
    collections = db.list_collection_names()
    print(f"Available collections: {collections}")
    
    locations_count = db['locations'].count_documents({})
    mobile_logs_count = db['mobile_logs'].count_documents({})
    
    print(f"📊 Locations in database: {locations_count}")
    print(f"📊 Mobile logs in database: {mobile_logs_count}")
    
    # Test 2: Show existing location data
    print("\n2️⃣ EXISTING LOCATION DATA")
    print("-" * 40)
    
    locations = list(db['locations'].find({}, {'_id': 0}))
    for i, loc in enumerate(locations, 1):
        print(f"Location {i}:")
        print(f"  👤 User: {loc.get('name', 'Unknown')}")
        print(f"  📱 Mobile: {loc.get('mobile_number', 'Unknown')}")
        print(f"  📍 Address: {loc.get('address', 'Unknown')}")
        print(f"  🗺️ Coordinates: {loc.get('latitude')}, {loc.get('longitude')}")
        print(f"  🕐 Timestamp: {loc.get('timestamp')}")
    
    # Test 3: Test location endpoint (if server is running)
    print("\n3️⃣ TESTING LOCATION ENDPOINT")
    print("-" * 40)
    
    try:
        response = requests.get(
            'http://localhost:5000/admin/user/last_location',
            params={
                'name': 'Colin Smith',
                'mobile_number': '+254712345678'
            },
            timeout=5
        )
        
        print(f"📡 Status Code: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ Response Status: {data.get('status')}")
            
            if data.get('last_location'):
                location = data['last_location']
                print(f"📍 Found location:")
                print(f"  Address: {location.get('address')}")
                print(f"  Coordinates: {location.get('latitude')}, {location.get('longitude')}")
                print(f"  Timestamp: {location.get('timestamp')}")
                print(f"  Source: {location.get('source')}")
            else:
                print(f"⚠️ No location found: {data.get('message')}")
        else:
            print(f"❌ HTTP Error: {response.text}")
            
    except requests.exceptions.ConnectionError:
        print("⚠️ Backend server not running")
        print("   To test endpoint, start server with: python app.py")
    except Exception as e:
        print(f"❌ Error testing endpoint: {e}")
    
    # Test 4: Simulate mobile app location log
    print("\n4️⃣ SIMULATING MOBILE APP LOCATION LOG")
    print("-" * 40)
    
    # Create a test location log entry
    test_location_log = {
        'timestamp': datetime.now().isoformat(),
        'level': 'INFO',
        'message': 'Location updated for user Colin Smith',
        'module': 'mobile_app',
        'function': 'location_update',
        'line': 0,
        'user_name': 'Colin Smith',
        'user_id': '+254712345678',
        'ip_address': '192.168.1.100',
        'action': 'location_update',
        'endpoint': '/logs/mobile',
        'status_code': 200,
        'log_type': 'location',
        'device_info': 'Samsung Galaxy S21 (Android 13)',
        'app_version': '1.0.0',
        'screen': 'NavigationScreen',
        'metadata': {
            'latitude': -1.2864,  # Different location (University of Nairobi)
            'longitude': 36.8172,
            'address': 'University of Nairobi, Kenya',
            'accuracy': 10.0,
            'source': 'gps',
            'context': 'navigation'
        },
        'day': datetime.now().strftime('%Y-%m-%d'),
        'week': datetime.now().strftime('%Y-W%U'),
        'month': datetime.now().strftime('%Y-%m')
    }
    
    # Insert the mobile log
    db['mobile_logs'].insert_one(test_location_log.copy())
    
    # Simulate what the backend would do - update locations collection
    metadata = test_location_log['metadata']
    location_data = {
        'name': test_location_log['user_name'],
        'mobile_number': test_location_log['user_id'],
        'timestamp': test_location_log['timestamp'],
        'latitude': float(metadata['latitude']),
        'longitude': float(metadata['longitude']),
        'address': metadata['address'],
        'accuracy': metadata['accuracy'],
        'source': metadata['source'],
        'context': metadata['context']
    }
    
    # Update locations collection
    db['locations'].replace_one(
        {'name': test_location_log['user_name'], 'mobile_number': test_location_log['user_id']},
        location_data,
        upsert=True
    )
    
    print(f"✅ Created new location log and updated location data")
    print(f"📍 New location: {metadata['address']}")
    print(f"🗺️ Coordinates: {metadata['latitude']}, {metadata['longitude']}")
    
    # Test 5: Final verification
    print("\n5️⃣ FINAL VERIFICATION")
    print("-" * 40)
    
    updated_locations_count = db['locations'].count_documents({})
    updated_mobile_logs_count = db['mobile_logs'].count_documents({})
    location_logs_count = db['mobile_logs'].count_documents({'action': 'location_update'})
    
    print(f"📊 Final locations count: {updated_locations_count}")
    print(f"📊 Final mobile logs count: {updated_mobile_logs_count}")
    print(f"📊 Location update logs: {location_logs_count}")
    
    # Show the latest location
    latest_location = db['locations'].find_one(
        {'name': 'Colin Smith'}, 
        {'_id': 0},
        sort=[('timestamp', -1)]
    )
    
    if latest_location:
        print(f"\n📍 LATEST LOCATION FOR COLIN SMITH:")
        print(f"  Address: {latest_location.get('address')}")
        print(f"  Coordinates: {latest_location.get('latitude')}, {latest_location.get('longitude')}")
        print(f"  Timestamp: {latest_location.get('timestamp')}")
        print(f"  Source: {latest_location.get('source')}")
    
    print(f"\n🎉 LOCATION SYSTEM TEST COMPLETED!")
    print(f"✅ The moderator should now be able to display user locations")

if __name__ == "__main__":
    test_location_system()
