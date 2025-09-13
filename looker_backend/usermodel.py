from pymongo import MongoClient
import os
from dotenv import load_dotenv
import logging

load_dotenv()

# MongoDB connection with fallback and error handling
def get_mongodb_client():
    """Get MongoDB client with fallback options"""
    try:
        # Try primary MongoDB URI (Atlas)
        primary_uri = os.getenv('MONGO_URI')
        if primary_uri:
            print(f"Trying primary MongoDB URI: {primary_uri.split('@')[0]}@***")
            client = MongoClient(primary_uri, serverSelectionTimeoutMS=5000)
            # Test the connection
            client.admin.command('ping')
            print("✅ Connected to MongoDB Atlas successfully")
            return client
    except Exception as e:
        print(f"❌ Failed to connect to MongoDB Atlas: {e}")
    
    try:
        # Fallback to local MongoDB
        local_uri = 'mongodb://localhost:27017/'
        print(f"Trying local MongoDB: {local_uri}")
        client = MongoClient(local_uri, serverSelectionTimeoutMS=3000)
        # Test the connection
        client.admin.command('ping')
        print("✅ Connected to local MongoDB successfully")
        return client
    except Exception as e:
        print(f"❌ Failed to connect to local MongoDB: {e}")
    
    # If both fail, return None or raise an exception
    print("❌ No MongoDB connection available")
    return None

# Initialize MongoDB connection
client = get_mongodb_client()
if client:
    db = client['looker_db']
    users_collection = db['users']
else:
    # Create dummy objects for testing when MongoDB is not available
    print("⚠️  Running without MongoDB - using dummy data")
    db = None
    users_collection = None

def create_user(name, mobile_number):
    # Check if user already exists (case-insensitive)
    if not users_collection:
        print("⚠️  MongoDB not available - simulating user creation")
        return True
    
    if users_collection.find_one({"name": {"$regex": f"^{name}$", "$options": "i"}, "mobile_number": mobile_number}):
        return False  # User already exists
    users_collection.insert_one({"name": name, "mobile_number": mobile_number})
    return True

def find_user(name, mobile_number):
    # Case-insensitive search for username
    if not users_collection:
        print("⚠️  MongoDB not available - simulating user lookup")
        # Return a dummy user for testing
        return {"name": name, "mobile_number": mobile_number}
    
    return users_collection.find_one({"name": {"$regex": f"^{name}$", "$options": "i"}, "mobile_number": mobile_number})

def list_users():
    if not users_collection:
        print("⚠️  MongoDB not available - returning empty user list")
        return []
    return list(users_collection.find({}, {"_id": 0}))

def get_user_by_name(name):
    # Case-insensitive search for username
    if not users_collection:
        print("⚠️  MongoDB not available - simulating user lookup by name")
        return {"name": name, "mobile_number": "dummy"}
    
    return users_collection.find_one({"name": {"$regex": f"^{name}$", "$options": "i"}}, {"_id": 0}) 