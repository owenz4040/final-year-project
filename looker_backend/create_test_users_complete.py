"""
Create test users and sample data for the moderator
"""

from pymongo import MongoClient
from datetime import datetime, timedelta
import random

def create_test_users_and_data():
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    print("🔍 CHECKING DATABASE COLLECTIONS:")
    print("=" * 50)
    
    # Check all collections
    collections = db.list_collection_names()
    print(f"Available collections: {collections}")
    
    # Check users collection
    users_count = db['users'].count_documents({})
    print(f"Users in database: {users_count}")
    
    if users_count > 0:
        users = list(db['users'].find({}, {'_id': 0}))
        print("Existing users:")
        for user in users:
            print(f"  - {user}")
    
    # Create test users including Owen
    test_users = [
        {
            'name': 'Owen Mwangi',
            'mobile_number': '+254701234567',
            'email': 'owen@example.com',
            'created_at': datetime.now()
        },
        {
            'name': 'Sarah Wanjiku',
            'mobile_number': '+254712345678',
            'email': 'sarah@example.com',
            'created_at': datetime.now()
        }
    ]
    
    print(f"\n👥 CREATING TEST USERS:")
    print("=" * 50)
    
    # Insert users
    for user in test_users:
        # Check if user already exists
        existing = db['users'].find_one({
            'name': user['name'], 
            'mobile_number': user['mobile_number']
        })
        
        if not existing:
            db['users'].insert_one(user)
            print(f"✅ Created user: {user['name']} ({user['mobile_number']})")
        else:
            print(f"⚠️ User already exists: {user['name']}")
    
    # Now create sample data for each user
    print(f"\n📊 CREATING SAMPLE DATA:")
    print("=" * 50)
    
    for user in test_users:
        name = user['name']
        mobile = user['mobile_number']
        
        print(f"\n🎯 Creating data for: {name}")
        
        # 1. Create search history
        search_queries = [
            "restaurants near me",
            "university of nairobi",
            "matatu stage cbd",
            "westgate mall",
            "kenyatta hospital",
            "uhuru park",
            "java house westlands",
            "nakumatt junction"
        ]
        
        search_history = []
        for i, query in enumerate(search_queries[:6]):  # Limit to 6 entries
            timestamp = datetime.now() - timedelta(days=i, hours=random.randint(1, 23))
            search_entry = {
                'name': name,
                'mobile_number': mobile,
                'query': query,
                'timestamp': timestamp,
                'action': 'search_location',
                'source': 'mobile_app'
            }
            search_history.append(search_entry)
        
        # Clear existing and insert new search history
        db['search_history'].delete_many({'name': name})
        if search_history:
            db['search_history'].insert_many(search_history)
            print(f"  ✅ Added {len(search_history)} search history entries")
        
        # 2. Create location history
        locations = [
            {"address": "University of Nairobi, Kenya", "lat": -1.2864, "lng": 36.8172},
            {"address": "Westgate Mall, Nairobi", "lat": -1.2667, "lng": 36.8103},
            {"address": "CBD, Nairobi", "lat": -1.2921, "lng": 36.8219},
            {"address": "Kenyatta Hospital, Nairobi", "lat": -1.3013, "lng": 36.8070},
            {"address": "Uhuru Park, Nairobi", "lat": -1.2894, "lng": 36.8258},
            {"address": "Kileleshwa, Nairobi", "lat": -1.2833, "lng": 36.7833}
        ]
        
        location_history = []
        for i, loc in enumerate(locations):
            timestamp = datetime.now() - timedelta(days=i, hours=random.randint(1, 23))
            location_entry = {
                'name': name,
                'mobile_number': mobile,
                'timestamp': timestamp,
                'latitude': loc['lat'],
                'longitude': loc['lng'],
                'address': loc['address'],
                'accuracy': round(random.uniform(5.0, 15.0), 2),
                'source': 'gps'
            }
            location_history.append(location_entry)
        
        # Clear existing and insert new location history
        db['locations'].delete_many({'name': name})
        if location_history:
            db['locations'].insert_many(location_history)
            print(f"  ✅ Added {len(location_history)} location history entries")
        
        # 3. Create saved places (my places)
        saved_places = [
            {"place_name": "Home", "address": "Kileleshwa, Nairobi", "lat": -1.2833, "lng": 36.7833},
            {"place_name": "Work", "address": "CBD, Nairobi", "lat": -1.2921, "lng": 36.8219},
            {"place_name": "Favorite Restaurant", "address": "Java House, Westlands", "lat": -1.2630, "lng": 36.8103},
            {"place_name": "Gym", "address": "Virgin Active, Westgate", "lat": -1.2667, "lng": 36.8103},
            {"place_name": "Shopping", "address": "Westgate Mall", "lat": -1.2667, "lng": 36.8103}
        ]
        
        my_places = []
        for i, place in enumerate(saved_places):
            timestamp = datetime.now() - timedelta(days=i*2, hours=random.randint(1, 23))
            place_entry = {
                'name': name,
                'mobile_number': mobile,
                'place_name': place['place_name'],
                'address': place['address'],
                'latitude': place['lat'],
                'longitude': place['lng'],
                'created_at': timestamp,
                'source': 'mobile_app'
            }
            my_places.append(place_entry)
        
        # Clear existing and insert new saved places
        db['my_places'].delete_many({'name': name})
        if my_places:
            db['my_places'].insert_many(my_places)
            print(f"  ✅ Added {len(my_places)} saved places")
        
        # 4. Add some mobile logs for this user
        mobile_logs = []
        actions = ['login', 'search_location', 'navigation_start', 'save_place', 'voice_search', 'location_update']
        
        for i in range(12):  # Create 12 mobile log entries
            timestamp = datetime.now() - timedelta(days=i, hours=random.randint(1, 23))
            action = random.choice(actions)
            
            log_entry = {
                'user_name': name,
                'mobile_number': mobile,
                'action': action,
                'timestamp': timestamp,
                'details': f'User {action.replace("_", " ")}',
                'metadata': {}
            }
            
            # Add location data for location-related actions
            if action in ['search_location', 'navigation_start', 'save_place', 'location_update']:
                loc = random.choice(locations)
                log_entry['metadata'] = {
                    'latitude': loc['lat'],
                    'longitude': loc['lng'],
                    'address': loc['address'],
                    'accuracy': round(random.uniform(5.0, 15.0), 2)
                }
                
                if action == 'search_location':
                    log_entry['metadata']['search_query'] = random.choice(search_queries)
                elif action == 'save_place':
                    log_entry['metadata']['place_name'] = random.choice(saved_places)['place_name']
            
            mobile_logs.append(log_entry)
        
        # Clear existing and insert new mobile logs for this user
        db['mobile_logs'].delete_many({'user_name': name})
        if mobile_logs:
            db['mobile_logs'].insert_many(mobile_logs)
            print(f"  ✅ Added {len(mobile_logs)} mobile log entries")
    
    # Final verification
    print(f"\n🔍 FINAL DATABASE STATUS:")
    print("=" * 50)
    
    total_users = db['users'].count_documents({})
    total_search = db['search_history'].count_documents({})
    total_locations = db['locations'].count_documents({})
    total_places = db['my_places'].count_documents({})
    total_logs = db['mobile_logs'].count_documents({})
    
    print(f"👥 Users: {total_users}")
    print(f"🔍 Search history entries: {total_search}")
    print(f"📍 Location history entries: {total_locations}")
    print(f"⭐ Saved places: {total_places}")
    print(f"📱 Mobile logs: {total_logs}")
    
    print(f"\n🎉 SETUP COMPLETE!")
    print("=" * 50)
    print("✅ Test users created: Owen Mwangi, Sarah Wanjiku")
    print("✅ Sample data populated for all users")
    print("✅ All user-specific endpoints now have data")
    print("\n💡 Test in moderator:")
    print("1. Start backend: python app.py")
    print("2. Start moderator: flutter run -d chrome")
    print("3. Select Owen Mwangi - should show data instead of 404 errors!")

if __name__ == "__main__":
    create_test_users_and_data()
