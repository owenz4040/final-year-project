"""
Check my_places collection structure and content
"""

from pymongo import MongoClient

def check_my_places():
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    print("=== MY_PLACES COLLECTION ANALYSIS ===")
    print("=" * 50)
    
    # Count total documents
    total_places = db['my_places'].count_documents({})
    print(f"Total documents in my_places: {total_places}")
    
    if total_places == 0:
        print("❌ No documents found in my_places collection!")
        print("This explains why moderator shows 'no saved places found'")
        return
    
    # Get sample documents
    print(f"\n📋 Sample documents (first 3):")
    places = list(db['my_places'].find({}, {'_id': 0}).limit(3))
    for i, place in enumerate(places, 1):
        print(f"{i}. {place}")
    
    # Check field names
    print(f"\n🔍 Field analysis:")
    sample_place = db['my_places'].find_one({}, {'_id': 0})
    if sample_place:
        print(f"Available fields: {list(sample_place.keys())}")
    
    # Check users for reference
    print(f"\n👥 Users in database:")
    users = list(db['users'].find({}, {'_id': 0}))
    for user in users:
        name = user.get('name')
        mobile = user.get('mobile_number')
        print(f"- {name} ({mobile})")
        
        # Check if this user has any saved places
        user_places = db['my_places'].count_documents({'name': name})
        user_places_by_user_name = db['my_places'].count_documents({'user_name': name})
        print(f"  Places with 'name' field: {user_places}")
        print(f"  Places with 'user_name' field: {user_places_by_user_name}")
    
    # Check different field name patterns
    print(f"\n🔍 Field name analysis:")
    name_field_count = db['my_places'].count_documents({'name': {'$exists': True}})
    user_name_field_count = db['my_places'].count_documents({'user_name': {'$exists': True}})
    user_field_count = db['my_places'].count_documents({'user': {'$exists': True}})
    
    print(f"Documents with 'name' field: {name_field_count}")
    print(f"Documents with 'user_name' field: {user_name_field_count}")
    print(f"Documents with 'user' field: {user_field_count}")

if __name__ == "__main__":
    check_my_places()
