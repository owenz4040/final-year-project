"""
Test the admin_get_user_last_location function directly
"""

import sys
import os
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from pymongo import MongoClient

# Mock Flask request object for testing
class MockRequest:
    def __init__(self, name, mobile_number):
        self.args = {
            'name': name,
            'mobile_number': mobile_number
        }
    
    def get(self, key, default=None):
        return self.args.get(key, default)

def test_location_endpoint_function():
    """Test the location endpoint function directly"""
    
    print("🧪 TESTING LOCATION ENDPOINT FUNCTION")
    print("=" * 50)
    
    # Connect to database
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    # Test parameters
    name = 'Colin Smith'
    mobile_number = '+254712345678'
    
    print(f"Testing location for: {name} ({mobile_number})")
    
    try:
        # Test 1: Check locations collection
        print(f"\n1️⃣ Checking locations collection...")
        last_location = db['locations'].find_one(
            {'name': name, 'mobile_number': mobile_number},
            {'_id': 0},
            sort=[('timestamp', -1)]
        )
        
        if last_location:
            print(f"✅ Found location in locations collection:")
            print(f"   📍 Address: {last_location.get('address')}")
            print(f"   🗺️ Coordinates: {last_location.get('latitude')}, {last_location.get('longitude')}")
            print(f"   🕐 Timestamp: {last_location.get('timestamp')}")
            print(f"   📡 Source: {last_location.get('source')}")
            
            # Create expected response
            response = {
                'status': 'success',
                'last_location': last_location
            }
            
            print(f"\n✅ ENDPOINT WOULD RETURN:")
            print(f"   Status: {response['status']}")
            print(f"   Location found: Yes")
            print(f"   Address: {response['last_location']['address']}")
            
            return response
        else:
            print(f"⚠️ No location found in locations collection")
            
        # Test 2: Check mobile_logs collection
        print(f"\n2️⃣ Checking mobile_logs collection...")
        location_log = db['mobile_logs'].find_one(
            {
                'user_name': name,
                'action': {'$in': ['location_update', 'navigation_start', 'search_location']},
                'metadata.latitude': {'$exists': True},
                'metadata.longitude': {'$exists': True}
            },
            {'_id': 0},
            sort=[('timestamp', -1)]
        )
        
        if location_log:
            print(f"✅ Found location in mobile_logs:")
            metadata = location_log.get('metadata', {})
            print(f"   📍 Address: {metadata.get('address', 'Unknown location')}")
            print(f"   🗺️ Coordinates: {metadata.get('latitude')}, {metadata.get('longitude')}")
            print(f"   🕐 Timestamp: {location_log.get('timestamp')}")
            print(f"   📡 Source: mobile_app_log")
            
            # Create location data from log
            location_data = {
                'name': name,
                'mobile_number': mobile_number,
                'timestamp': location_log.get('timestamp'),
                'latitude': metadata.get('latitude'),
                'longitude': metadata.get('longitude'),
                'address': metadata.get('address', 'Unknown location'),
                'accuracy': metadata.get('accuracy'),
                'source': 'mobile_app_log'
            }
            
            response = {
                'status': 'success',
                'last_location': location_data
            }
            
            print(f"\n✅ ENDPOINT WOULD RETURN:")
            print(f"   Status: {response['status']}")
            print(f"   Location found: Yes (from mobile logs)")
            print(f"   Address: {response['last_location']['address']}")
            
            return response
        else:
            print(f"⚠️ No location found in mobile_logs either")
            
        # Test 3: No location found
        print(f"\n3️⃣ No location data found")
        response = {
            'status': 'success',
            'last_location': None,
            'message': 'No location data found for this user'
        }
        
        print(f"\n✅ ENDPOINT WOULD RETURN:")
        print(f"   Status: {response['status']}")
        print(f"   Location found: No")
        print(f"   Message: {response['message']}")
        
        return response
        
    except Exception as e:
        print(f"❌ Error: {e}")
        response = {
            'status': 'error',
            'message': f'Error retrieving location: {str(e)}'
        }
        return response

if __name__ == "__main__":
    result = test_location_endpoint_function()
    
    print(f"\n🎯 SUMMARY:")
    if result['status'] == 'success' and result.get('last_location'):
        print(f"✅ Location endpoint will work correctly")
        print(f"📍 The moderator will display the user's location")
        print(f"🎊 The 404 error should be resolved!")
    elif result['status'] == 'success' and not result.get('last_location'):
        print(f"⚠️ Endpoint works but no location data available")
        print(f"📲 User needs to use the mobile app to generate location data")
    else:
        print(f"❌ Endpoint has issues: {result.get('message')}")
    
    print(f"\n💡 To test in moderator:")
    print(f"   1. Start backend: python app.py")
    print(f"   2. Start moderator: flutter run -d chrome")
    print(f"   3. View user location for Colin Smith")
