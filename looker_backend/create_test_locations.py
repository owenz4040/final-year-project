"""
Create test location data for users to test the location endpoint
"""

from pymongo import MongoClient
from datetime import datetime, timedelta
import json

def create_test_location_data():
    """Create test location data for the users"""
    
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    # Create locations collection if it doesn't exist
    locations_collection = db['locations']
    mobile_logs_collection = db['mobile_logs']
    
    # Test location data
    test_locations = [
        {
            'name': 'Colin Smith',
            'mobile_number': '+254712345678',
            'timestamp': datetime.now().isoformat(),
            'latitude': -1.2921,  # Nairobi coordinates
            'longitude': 36.8219,
            'address': 'Nairobi CBD, Kenya',
            'accuracy': 15.0,
            'source': 'gps'
        }
    ]
    
    # Insert location data
    for location in test_locations:
        # Insert into locations collection
        locations_collection.insert_one(location.copy())
        
        # Also create a mobile log entry for this location update
        location_log = {
            'timestamp': location['timestamp'],
            'level': 'INFO',
            'message': f'Location updated for user {location["name"]}',
            'module': 'mobile_app',
            'function': 'location_update',
            'line': 0,
            'user_name': location['name'],
            'user_id': location['mobile_number'],
            'ip_address': '192.168.1.100',
            'action': 'location_update',
            'endpoint': '/logs/mobile',
            'status_code': 200,
            'log_type': 'location',
            'device_info': 'Samsung Galaxy S21 (Android 13)',
            'app_version': '1.0.0',
            'screen': 'NavigationScreen',
            'metadata': {
                'latitude': location['latitude'],
                'longitude': location['longitude'],
                'address': location['address'],
                'accuracy': location['accuracy'],
                'source': location['source']
            },
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        }
        
        mobile_logs_collection.insert_one(location_log)
    
    print(f"✅ Created {len(test_locations)} test location entries")
    print("📍 Test locations include:")
    for loc in test_locations:
        print(f"  - {loc['name']} at {loc['address']} ({loc['latitude']}, {loc['longitude']})")
    
    # Show counts
    locations_count = locations_collection.count_documents({})
    print(f"\n📊 Total locations in database: {locations_count}")
    
    mobile_logs_count = mobile_logs_collection.count_documents({'action': 'location_update'})
    print(f"📊 Location logs in mobile_logs: {mobile_logs_count}")

def test_location_endpoint():
    """Test the location endpoint we just created"""
    print("\n🧪 TESTING LOCATION ENDPOINT")
    print("=" * 40)
    
    try:
        import requests
        
        # Test the endpoint
        response = requests.get(
            'http://localhost:5000/admin/user/last_location',
            params={
                'name': 'Colin Smith',
                'mobile_number': '+254712345678'
            }
        )
        
        print(f"Status Code: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            print(f"Response: {json.dumps(data, indent=2)}")
            
            if data.get('status') == 'success' and data.get('last_location'):
                location = data['last_location']
                print(f"\n✅ SUCCESS: Found location for Colin Smith")
                print(f"📍 Address: {location.get('address', 'Unknown')}")
                print(f"🗺️ Coordinates: {location.get('latitude')}, {location.get('longitude')}")
                print(f"🕐 Timestamp: {location.get('timestamp')}")
            else:
                print(f"⚠️ No location found: {data.get('message', 'Unknown')}")
        else:
            print(f"❌ Error: {response.text}")
            
    except requests.exceptions.ConnectionError:
        print("❌ Backend server not running. Start it with: python app.py")
    except Exception as e:
        print(f"❌ Error testing endpoint: {e}")

if __name__ == "__main__":
    print("📍 CREATING TEST LOCATION DATA")
    print("=" * 50)
    
    create_test_location_data()
    test_location_endpoint()
    
    print("\n🎉 Location data created! Now test the moderator panel location feature.")
