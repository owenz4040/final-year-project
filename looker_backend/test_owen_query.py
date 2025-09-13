"""
Test the exact query used in the my_places endpoint
"""

from pymongo import MongoClient

def test_owen_query():
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    print("🧪 TESTING OWEN MY_PLACES QUERY")
    print("=" * 40)
    
    name = "owen"
    
    # Test the exact query from the endpoint
    print(f"Query: db['my_places'].find({{'name': '{name}'}}, {{'_id': 0}})")
    
    user_places = list(db['my_places'].find(
        {'name': name},
        {'_id': 0}
    ).sort('created_at', -1).limit(100))
    
    print(f"Results: {len(user_places)} places found")
    
    if user_places:
        print(f"\n📋 Owen's saved places:")
        for i, place in enumerate(user_places, 1):
            place_name = place.get('place_name', 'No name')
            address = place.get('address', 'No address')
            print(f"  {i}. {place_name} - {address}")
        
        print(f"\n✅ Query works correctly!")
        print(f"✅ Data exists for Owen")
        print(f"✅ The endpoint should return these places")
        
        # Test the mobile logs query too
        print(f"\n🔍 Testing mobile logs query...")
        place_logs = list(db['mobile_logs'].find(
            {
                'user_name': name,
                'action': {'$in': ['save_place', 'add_favorite', 'bookmark_location', 'save_location']}
            },
            {'_id': 0}
        ).sort('timestamp', -1).limit(100))
        
        print(f"Mobile logs with save actions: {len(place_logs)} found")
        
        return True
    else:
        print(f"❌ No places found for Owen!")
        print(f"❌ This explains the 'no saved places' error")
        return False

if __name__ == "__main__":
    success = test_owen_query()
    
    if success:
        print(f"\n🎯 CONCLUSION:")
        print(f"✅ Data exists and query works")
        print(f"✅ The endpoint should work correctly")
        print(f"💡 Issue might be:")
        print(f"   - Backend server not running properly")
        print(f"   - Frontend calling wrong endpoint") 
        print(f"   - Network/connection issue")
        print(f"   - Browser cache issue")
    else:
        print(f"\n⚠️ Data issue found - need to check data creation")
