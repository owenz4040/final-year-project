"""
Create comprehensive sample data for Owen and Sam to test moderator user details
"""

from pymongo import MongoClient
from datetime import datetime, timedelta
import random

def create_sample_data():
    print("🎯 CREATING SAMPLE USER DATA")
    print("=" * 50)
    
    client = MongoClient('mongodb://localhost:27017/')
    db = client['looker_db']
    
    # User data (from your existing database)
    users = [
        {"name": "owen", "mobile_number": "0703551813"},
        {"name": "sam", "mobile_number": "687d33fa2e9144387b8ae426"}
    ]
    
    # Clear existing test data first
    print("🧹 Cleaning existing test data...")
    db['locations'].delete_many({"name": {"$in": ["owen", "sam"]}})
    db['search_history'].delete_many({"name": {"$in": ["owen", "sam"]}})
    db['my_places'].delete_many({"name": {"$in": ["owen", "sam"]}})
    db['mobile_logs'].delete_many({"user_name": {"$in": ["owen", "sam"]}})
    
    for user in users:
        name = user.get('name', 'Unknown')
        mobile = user.get('mobile_number', 'No mobile')
        print(f"👤 {name} ({mobile})")
    
    # Create sample data for each user
    print(f"\n📊 CREATING SAMPLE DATA:")
    print("=" * 40)
    
    for user in users:
        name = user.get('name')
        mobile = user.get('mobile_number')
        
        if not name or not mobile:
            continue
            
        print(f"\n🎯 Creating data for: {name}")
        
        # 1. Create search history
        search_queries = [
            "restaurants near me",
            "university of nairobi",
            "matatu stage cbd",
            "westgate mall",
            "kenyatta hospital",
            "uhuru park"
        ]
        
        search_history = []
        for i, query in enumerate(search_queries):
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
        
        # Insert search history
        if search_history:
            db['search_history'].insert_many(search_history)
            print(f"  ✅ Added {len(search_history)} search history entries")
        
        # 2. Create location history
        locations = [
            {"address": "University of Nairobi, Kenya", "lat": -1.2864, "lng": 36.8172},
            {"address": "Westgate Mall, Nairobi", "lat": -1.2667, "lng": 36.8103},
            {"address": "CBD, Nairobi", "lat": -1.2921, "lng": 36.8219},
            {"address": "Kenyatta Hospital, Nairobi", "lat": -1.3013, "lng": 36.8070},
            {"address": "Uhuru Park, Nairobi", "lat": -1.2894, "lng": 36.8258}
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
                'accuracy': random.uniform(5.0, 15.0),
                'source': 'gps'
            }
            location_history.append(location_entry)
        
        # Insert location history
        if location_history:
            db['locations'].insert_many(location_history)
            print(f"  ✅ Added {len(location_history)} location history entries")
        
        # 3. Create saved places (my places)
        saved_places = [
            {"place_name": "Home", "address": "Kileleshwa, Nairobi", "lat": -1.2833, "lng": 36.7833},
            {"place_name": "Work", "address": "CBD, Nairobi", "lat": -1.2921, "lng": 36.8219},
            {"place_name": "Favorite Restaurant", "address": "Java House, Westlands", "lat": -1.2630, "lng": 36.8103},
            {"place_name": "Gym", "address": "Virgin Active, Westgate", "lat": -1.2667, "lng": 36.8103}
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
        
        # Insert saved places
        if my_places:
            db['my_places'].insert_many(my_places)
            print(f"  ✅ Added {len(my_places)} saved places")
        
        # 4. Add some mobile logs for this user
        mobile_logs = []
        actions = ['login', 'search_location', 'navigation_start', 'save_place', 'voice_search']
        
        for i in range(10):  # Create 10 mobile log entries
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
            if action in ['search_location', 'navigation_start', 'save_place']:
                loc = random.choice(locations)
                log_entry['metadata'] = {
                    'latitude': loc['lat'],
                    'longitude': loc['lng'],
                    'address': loc['address'],
                    'accuracy': random.uniform(5.0, 15.0)
                }
                
                if action == 'search_location':
                    log_entry['metadata']['search_query'] = random.choice(search_queries)
                elif action == 'save_place':
                    log_entry['metadata']['place_name'] = random.choice(saved_places)['place_name']
            
            mobile_logs.append(log_entry)
        
        # Insert mobile logs
        if mobile_logs:
            db['mobile_logs'].insert_many(mobile_logs)
            print(f"  ✅ Added {len(mobile_logs)} mobile log entries")
    
    # Sample locations in Kenya
    sample_locations = [
        {"address": "Nairobi CBD, Kenya", "lat": -1.2921, "lng": 36.8219},
        {"address": "Westlands, Nairobi", "lat": -1.2676, "lng": 36.8108},
        {"address": "Karen, Nairobi", "lat": -1.3197, "lng": 36.7085},
        {"address": "Kiambu, Kenya", "lat": -1.1714, "lng": 36.8356},
        {"address": "Thika, Kenya", "lat": -1.0332, "lng": 37.0693},
        {"address": "Machakos, Kenya", "lat": -1.5177, "lng": 37.2634},
        {"address": "Nakuru, Kenya", "lat": -0.3031, "lng": 36.0800},
        {"address": "Eldoret, Kenya", "lat": 0.5143, "lng": 35.2698}
    ]
    
    # Sample search queries
    search_queries = [
        "hospital near me",
        "gas station",
        "supermarket",
        "bank ATM",
        "restaurant",
        "school",
        "pharmacy",
        "bus stop",
        "police station",
        "church"
    ]
    
    # Sample place names for saving
    place_names = [
        "Home",
        "Office",
        "Favorite Restaurant",
        "Gym",
        "Shopping Mall",
        "Friend's House",
        "Doctor's Clinic",
        "Bank Branch"
    ]
    
    for user in users:
        name = user["name"]
        mobile = user["mobile_number"]
        
        print(f"\n📱 Creating data for {name.title()} ({mobile})")
        
        # 1. CREATE LOCATION HISTORY
        print(f"   📍 Creating location history...")
        locations_data = []
        for i in range(5):  # 5 location entries
            location = random.choice(sample_locations)
            timestamp = datetime.now() - timedelta(days=random.randint(1, 30), 
                                                 hours=random.randint(0, 23))
            
            location_entry = {
                "name": name,
                "mobile_number": mobile,
                "timestamp": timestamp.isoformat(),
                "latitude": location["lat"],
                "longitude": location["lng"],
                "address": location["address"],
                "accuracy": round(random.uniform(5.0, 20.0), 1),
                "source": random.choice(["gps", "network", "mobile_app"])
            }
            locations_data.append(location_entry)
        
        # Insert locations
        if locations_data:
            result = db['locations'].insert_many(locations_data)
            print(f"      ✅ Inserted {len(result.inserted_ids)} locations")
        
        # 2. CREATE SEARCH HISTORY
        print(f"   🔍 Creating search history...")
        search_data = []
        mobile_logs_search = []
        
        for i in range(7):  # 7 search entries
            query = random.choice(search_queries)
            location = random.choice(sample_locations)
            timestamp = datetime.now() - timedelta(days=random.randint(1, 20), 
                                                 hours=random.randint(0, 23))
            
            # Search history entry
            search_entry = {
                "name": name,
                "mobile_number": mobile,
                "query": query,
                "timestamp": timestamp.isoformat(),
                "location": {
                    "latitude": location["lat"],
                    "longitude": location["lng"],
                    "address": location["address"]
                },
                "source": "mobile_app"
            }
            search_data.append(search_entry)
            
            # Also create mobile log entry
            mobile_log_entry = {
                "user_name": name,
                "mobile_number": mobile,
                "action": "search_location",
                "timestamp": timestamp.isoformat(),
                "details": f"Searched for: {query}",
                "metadata": {
                    "search_query": query,
                    "latitude": location["lat"],
                    "longitude": location["lng"],
                    "address": location["address"]
                }
            }
            mobile_logs_search.append(mobile_log_entry)
        
        # Insert search history
        if search_data:
            result = db['search_history'].insert_many(search_data)
            print(f"      ✅ Inserted {len(result.inserted_ids)} search entries")
        
        # 3. CREATE SAVED PLACES (MY PLACES)
        print(f"   💾 Creating saved places...")
        places_data = []
        mobile_logs_places = []
        place_names_copy = place_names.copy()  # Make a copy to avoid modifying original
        
        for i in range(4):  # 4 saved places
            if not place_names_copy:
                break
            place_name = random.choice(place_names_copy)
            location = random.choice(sample_locations)
            timestamp = datetime.now() - timedelta(days=random.randint(1, 15), 
                                                 hours=random.randint(0, 23))
            
            # My places entry
            place_entry = {
                "name": name,
                "mobile_number": mobile,
                "place_name": place_name,
                "latitude": location["lat"],
                "longitude": location["lng"],
                "address": location["address"],
                "created_at": timestamp.isoformat(),
                "category": random.choice(["personal", "work", "health", "shopping"]),
                "notes": f"Saved {place_name.lower()} for easy access"
            }
            places_data.append(place_entry)
            
            # Also create mobile log entry
            mobile_log_entry = {
                "user_name": name,
                "mobile_number": mobile,
                "action": "save_place",
                "timestamp": timestamp.isoformat(),
                "details": f"Saved place: {place_name}",
                "metadata": {
                    "place_name": place_name,
                    "latitude": location["lat"],
                    "longitude": location["lng"],
                    "address": location["address"]
                }
            }
            mobile_logs_places.append(mobile_log_entry)
            
            # Remove used place name to avoid duplicates
            place_names_copy.remove(place_name)
        
        # Insert saved places
        if places_data:
            result = db['my_places'].insert_many(places_data)
            print(f"      ✅ Inserted {len(result.inserted_ids)} saved places")
        
        # 4. CREATE ADDITIONAL MOBILE LOGS
        print(f"   📱 Creating mobile logs...")
        additional_logs = []
        
        # Login logs
        for i in range(3):
            timestamp = datetime.now() - timedelta(days=random.randint(1, 10))
            log_entry = {
                "user_name": name,
                "mobile_number": mobile,
                "action": "user_login",
                "timestamp": timestamp.isoformat(),
                "details": f"User {name} logged in successfully"
            }
            additional_logs.append(log_entry)
        
        # Navigation logs
        for i in range(2):
            location = random.choice(sample_locations)
            timestamp = datetime.now() - timedelta(days=random.randint(1, 7))
            log_entry = {
                "user_name": name,
                "mobile_number": mobile,
                "action": "navigation_start",
                "timestamp": timestamp.isoformat(),
                "details": f"Started navigation to {location['address']}",
                "metadata": {
                    "destination": location["address"],
                    "latitude": location["lat"],
                    "longitude": location["lng"]
                }
            }
            additional_logs.append(log_entry)
        
        # Combine all mobile logs
        all_mobile_logs = mobile_logs_search + mobile_logs_places + additional_logs
        
        if all_mobile_logs:
            result = db['mobile_logs'].insert_many(all_mobile_logs)
            print(f"      ✅ Inserted {len(result.inserted_ids)} mobile logs")
    
    print(f"\n✅ SAMPLE DATA CREATION COMPLETE!")
    print(f"📊 Summary:")
    
    # Verify data
    for user in users:
        name = user["name"]
        locations_count = db['locations'].count_documents({"name": name})
        search_count = db['search_history'].count_documents({"name": name})
        places_count = db['my_places'].count_documents({"name": name})
        logs_count = db['mobile_logs'].count_documents({"user_name": name})
        
        print(f"   {name.title()}:")
        print(f"     📍 Locations: {locations_count}")
        print(f"     🔍 Search History: {search_count}")
        print(f"     💾 Saved Places: {places_count}")
        print(f"     📱 Mobile Logs: {logs_count}")
    
    print(f"\n🎯 Now test in moderator:")
    print(f"   1. Select Owen or Sam")
    print(f"   2. Check User Details - should show location history")
    print(f"   3. Check My Places - should show saved places")
    print(f"   4. Check Search History - should show search queries")
    print(f"   ✅ No more 'not found' errors!")

if __name__ == "__main__":
    create_sample_data()
