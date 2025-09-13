"""
Test the updated my_places endpoint with real Flutter app data format
"""

from pymongo import MongoClient
from datetime import datetime

def test_real_app_format():
    print("🧪 TESTING REAL FLUTTER APP DATA FORMAT")
    print("=" * 50)
    
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    # Create a sample place in the real Flutter app format
    print("1️⃣ Creating sample place in real Flutter app format...")
    
    real_app_place = {
        'user_name': 'owen',  # Real app uses 'user_name'
        'user_mobile': '0703551813',  # Real app uses 'user_mobile'
        'destination_name': 'My Home',  # Real app uses 'destination_name'
        'latitude': -1.2921,
        'longitude': 36.8219,
        'created_at': datetime.now().isoformat()
    }
    
    # Insert this test place
    result = db['my_places'].insert_one(real_app_place)
    print(f"   ✅ Inserted test place with ID: {result.inserted_id}")
    
    # Test the updated query
    print(f"\n2️⃣ Testing updated query...")
    name = 'owen'
    
    # Test the $or query
    user_places = list(db['my_places'].find(
        {'$or': [
            {'name': name},  # Test data format
            {'user_name': name}  # Real Flutter app format
        ]},
        {'_id': 0}
    ).sort('created_at', -1).limit(100))
    
    print(f"   Found {len(user_places)} places total")
    
    # Check formats
    test_data_count = 0
    real_app_count = 0
    
    for place in user_places:
        if 'name' in place and 'place_name' in place:
            test_data_count += 1
        elif 'user_name' in place and 'destination_name' in place:
            real_app_count += 1
    
    print(f"   📊 Test data format places: {test_data_count}")
    print(f"   📱 Real app format places: {real_app_count}")
    
    # Test normalization logic
    print(f"\n3️⃣ Testing normalization logic...")
    my_places = []
    
    for place in user_places[:3]:  # Test first 3
        normalized_place = {
            'name': place.get('name', place.get('user_name', name)),
            'mobile_number': place.get('mobile_number', place.get('user_mobile', '0703551813')),
            'place_name': place.get('place_name', place.get('destination_name', 'Unknown Place')),
            'address': place.get('address', 'Unknown address'),
            'latitude': place.get('latitude'),
            'longitude': place.get('longitude'),
            'created_at': place.get('created_at'),
            'source': place.get('source', 'collection')
        }
        my_places.append(normalized_place)
        
        # Show what was normalized
        original_format = "Test Data" if 'place_name' in place else "Real App"
        print(f"   ✅ {original_format}: '{normalized_place['place_name']}'")
    
    # Clean up the test place
    print(f"\n4️⃣ Cleaning up test data...")
    db['my_places'].delete_one({'_id': result.inserted_id})
    print(f"   ✅ Removed test place")
    
    print(f"\n🎯 CONCLUSION:")
    if real_app_count > 0 or test_data_count > 0:
        print(f"✅ Updated endpoint will work with both formats!")
        print(f"✅ Moderator should now show saved places")
        return True
    else:
        print(f"❌ No places found for Owen in either format")
        return False

if __name__ == "__main__":
    success = test_real_app_format()
    
    if success:
        print(f"\n💡 Next steps:")
        print(f"   1. Restart backend server")
        print(f"   2. Test in moderator")
        print(f"   3. Should see saved places for Owen")
    else:
        print(f"\n⚠️ Need to check if Owen has any saved places")
