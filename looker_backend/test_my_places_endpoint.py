"""
Test the my_places endpoint specifically
"""

from pymongo import MongoClient
import urllib.parse

def test_my_places_endpoint():
    print("🧪 TESTING MY PLACES ENDPOINT")
    print("=" * 50)
    
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    # Test parameters
    name = 'owen'
    mobile_number = '0703551813'
    
    print(f"Testing for user: {name} ({mobile_number})")
    
    # 1. Check my_places collection directly
    print(f"\n1️⃣ Checking my_places collection...")
    user_places = list(db['my_places'].find(
        {'name': name},
        {'_id': 0}
    ).sort('created_at', -1).limit(100))
    
    print(f"   Found {len(user_places)} places in my_places collection")
    if user_places:
        for i, place in enumerate(user_places[:3]):  # Show first 3
            print(f"   📍 {i+1}. {place.get('place_name', 'No name')} at {place.get('address', 'No address')}")
    
    # 2. Check mobile_logs for saved place activities
    print(f"\n2️⃣ Checking mobile_logs for saved places...")
    place_logs = list(db['mobile_logs'].find(
        {
            'user_name': name,
            'action': {'$in': ['save_place', 'add_favorite', 'bookmark_location', 'save_location']}
        },
        {'_id': 0}
    ).sort('timestamp', -1).limit(100))
    
    print(f"   Found {len(place_logs)} place logs in mobile_logs")
    if place_logs:
        for i, log in enumerate(place_logs[:3]):  # Show first 3
            place_name = log.get('metadata', {}).get('place_name', 
                        log.get('metadata', {}).get('location_name',
                        log.get('details', 'Saved Place')))
            print(f"   📱 {i+1}. {place_name} (from mobile log)")
    
    # 3. Simulate the endpoint logic
    print(f"\n3️⃣ Simulating endpoint logic...")
    my_places = []
    
    # Add from my_places collection
    for place in user_places:
        my_places.append(place)
        print(f"   ➕ Added from collection: {place.get('place_name', 'No name')}")
    
    # Add from mobile logs
    existing_places = {place.get('place_name', '') for place in my_places}
    print(f"   🔍 Existing place names: {existing_places}")
    
    for log in place_logs:
        place_name = log.get('metadata', {}).get('place_name', 
                    log.get('metadata', {}).get('location_name',
                    log.get('details', 'Saved Place')))
        
        print(f"   🧪 Checking log place: '{place_name}'")
        
        if place_name not in existing_places:
            place_entry = {
                'name': name,
                'mobile_number': mobile_number,
                'place_name': place_name,
                'created_at': log.get('timestamp'),
                'source': 'mobile_app'
            }
            
            # Add location details if available
            metadata = log.get('metadata', {})
            if 'latitude' in metadata:
                place_entry.update({
                    'latitude': metadata['latitude'],
                    'longitude': metadata['longitude'],
                    'address': metadata.get('address', 'Unknown address')
                })
            
            my_places.append(place_entry)
            existing_places.add(place_name)
            print(f"   ➕ Added from log: {place_name}")
        else:
            print(f"   ⏭️ Skipped duplicate: {place_name}")
    
    # Sort by created_at/timestamp
    my_places.sort(key=lambda x: str(x.get('created_at', x.get('timestamp', ''))), reverse=True)
    
    print(f"\n✅ FINAL RESULT:")
    print(f"   Total places found: {len(my_places)}")
    
    if my_places:
        print(f"   📋 Places list:")
        for i, place in enumerate(my_places):
            place_name = place.get('place_name', 'No name')
            address = place.get('address', 'No address')
            source = place.get('source', 'collection')
            print(f"      {i+1}. {place_name} at {address} (from {source})")
        
        # Create response like the endpoint
        response = {
            'status': 'success', 
            'my_places': my_places,
            'total': len(my_places)
        }
        print(f"\n🎯 Endpoint would return SUCCESS with {len(my_places)} places")
        return response
    else:
        print(f"   ❌ No places found!")
        response = {
            'status': 'success', 
            'my_places': [],
            'total': 0
        }
        print(f"\n⚠️ Endpoint would return empty list")
        return response

if __name__ == "__main__":
    result = test_my_places_endpoint()
    
    if result['total'] > 0:
        print(f"\n🎊 SUCCESS! The endpoint should work correctly now.")
        print(f"💡 If moderator still shows 'no saved places', try:")
        print(f"   1. Restart the backend server")
        print(f"   2. Refresh the moderator page")
        print(f"   3. Clear browser cache")
    else:
        print(f"\n❌ Issue still exists - no places found for Owen")
        print(f"💡 Need to check data creation or endpoint logic")
