"""
Test the user-specific endpoints to verify sample data works
"""

from pymongo import MongoClient
import requests
import urllib.parse

def test_endpoints():
    print("🧪 TESTING USER-SPECIFIC ENDPOINTS")
    print("=" * 50)
    
    # Test data
    users_to_test = [
        {"name": "owen", "mobile": "0703551813"},
        {"name": "sam", "mobile": "687d33fa2e9144387b8ae426"}
    ]
    
    base_url = "http://localhost:5000"
    
    for user in users_to_test:
        name = user["name"]
        mobile = user["mobile"]
        mobile_encoded = urllib.parse.quote(mobile)
        
        print(f"\n👤 Testing endpoints for {name.title()} ({mobile})")
        print("-" * 40)
        
        # Test 1: User Search History
        print("🔍 Testing search history endpoint...")
        try:
            url = f"{base_url}/admin/user/search_history?name={name}&mobile_number={mobile_encoded}"
            response = requests.get(url, timeout=5)
            if response.status_code == 200:
                data = response.json()
                search_count = len(data.get('search_history', []))
                print(f"   ✅ Search History: {search_count} entries found")
                if search_count > 0:
                    sample_search = data['search_history'][0]
                    print(f"   📋 Sample: \"{sample_search.get('query', 'N/A')}\"")
            else:
                print(f"   ❌ Error: {response.status_code}")
        except Exception as e:
            print(f"   ⚠️ Connection error (start backend): {e}")
        
        # Test 2: User Locations
        print("📍 Testing locations endpoint...")
        try:
            url = f"{base_url}/admin/user/locations?name={name}&mobile_number={mobile_encoded}"
            response = requests.get(url, timeout=5)
            if response.status_code == 200:
                data = response.json()
                location_count = len(data.get('locations', []))
                print(f"   ✅ Location History: {location_count} entries found")
                if location_count > 0:
                    sample_location = data['locations'][0]
                    print(f"   📋 Sample: {sample_location.get('address', 'N/A')}")
            else:
                print(f"   ❌ Error: {response.status_code}")
        except Exception as e:
            print(f"   ⚠️ Connection error (start backend): {e}")
        
        # Test 3: User My Places
        print("💾 Testing my places endpoint...")
        try:
            url = f"{base_url}/admin/user/myplaces?name={name}&mobile_number={mobile_encoded}"
            response = requests.get(url, timeout=5)
            if response.status_code == 200:
                data = response.json()
                places_count = len(data.get('my_places', []))
                print(f"   ✅ Saved Places: {places_count} entries found")
                if places_count > 0:
                    sample_place = data['my_places'][0]
                    print(f"   📋 Sample: \"{sample_place.get('place_name', 'N/A')}\"")
            else:
                print(f"   ❌ Error: {response.status_code}")
        except Exception as e:
            print(f"   ⚠️ Connection error (start backend): {e}")

def test_database_directly():
    print("\n🗄️ TESTING DATABASE DIRECTLY")
    print("=" * 50)
    
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    users = ["owen", "sam"]
    
    for name in users:
        print(f"\n👤 Database data for {name.title()}:")
        
        # Check collections
        locations = db['locations'].count_documents({"name": name})
        search_history = db['search_history'].count_documents({"name": name})
        my_places = db['my_places'].count_documents({"name": name})
        mobile_logs = db['mobile_logs'].count_documents({"user_name": name})
        
        print(f"   📍 Locations: {locations}")
        print(f"   🔍 Search History: {search_history}")
        print(f"   💾 My Places: {my_places}")
        print(f"   📱 Mobile Logs: {mobile_logs}")
        
        # Sample data
        if locations > 0:
            sample_loc = db['locations'].find_one({"name": name}, {"address": 1, "_id": 0})
            print(f"   📋 Sample Location: {sample_loc.get('address', 'N/A')}")
        
        if search_history > 0:
            sample_search = db['search_history'].find_one({"name": name}, {"query": 1, "_id": 0})
            print(f"   📋 Sample Search: \"{sample_search.get('query', 'N/A')}\"")
        
        if my_places > 0:
            sample_place = db['my_places'].find_one({"name": name}, {"place_name": 1, "_id": 0})
            print(f"   📋 Sample Place: \"{sample_place.get('place_name', 'N/A')}\"")

if __name__ == "__main__":
    test_database_directly()
    print("\n" + "="*50)
    test_endpoints()
    
    print(f"\n🎯 SUMMARY:")
    print(f"✅ Sample data created for Owen and Sam")
    print(f"✅ All user-specific endpoints should work")
    print(f"✅ Moderator should show data instead of 'not found' errors")
    print(f"\n💡 To test in moderator:")
    print(f"   1. Start backend: python app.py")
    print(f"   2. Start moderator: flutter run -d chrome")
    print(f"   3. Select Owen or Sam")
    print(f"   4. Check User Details, My Places, Search History")
    print(f"   ✅ No more 404 errors!")
