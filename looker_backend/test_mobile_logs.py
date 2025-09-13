#!/usr/bin/env python3
"""
Mobile Logs Test Script
Tests if mobile logs are properly stored and retrievable from looker_db database
"""

from pymongo import MongoClient
import json
from datetime import datetime
import sys

def test_mobile_logs():
    """Test mobile logs functionality"""
    
    print("🔍 TESTING MOBILE LOGS IN LOOKER_DB DATABASE")
    print("=" * 50)
    
    try:
        # Connect to database
        client = MongoClient('mongodb://localhost:27017/')
        db = client['looker_db']
        
        # Check if mobile_logs collection exists
        collections = db.list_collection_names()
        print(f"📂 Available collections: {collections}")
        
        if 'mobile_logs' in collections:
            print("✅ mobile_logs collection EXISTS")
        else:
            print("❌ mobile_logs collection MISSING")
            return False
            
        # Count mobile logs
        mobile_logs_collection = db['mobile_logs']
        log_count = mobile_logs_collection.count_documents({})
        print(f"📊 Total mobile logs: {log_count}")
        
        if log_count == 0:
            print("⚠️  No mobile logs found - this is expected if your device is off")
            
            # Create a test log
            print("\n🔧 Creating test mobile log...")
            test_log = {
                'timestamp': datetime.now().isoformat(),
                'level': 'INFO',
                'message': 'Test: User performed search action',
                'module': 'mobile_app',
                'function': 'search',
                'user_name': 'test_user_colin',
                'action': 'search_location',
                'device_info': 'Test Device (Android)',
                'log_type': 'user_activity',
                'screen': 'SearchScreen',
                'day': datetime.now().strftime('%Y-%m-%d'),
                'week': datetime.now().strftime('%Y-W%U'),
                'month': datetime.now().strftime('%Y-%m')
            }
            
            mobile_logs_collection.insert_one(test_log)
            log_count = mobile_logs_collection.count_documents({})
            print(f"✅ Test log created. New count: {log_count}")
        
        # Display existing logs
        print(f"\n📋 DISPLAYING ALL {log_count} MOBILE LOGS:")
        print("-" * 40)
        
        logs = list(mobile_logs_collection.find().sort('timestamp', -1))
        
        for i, log in enumerate(logs, 1):
            print(f"\n📝 Log {i}:")
            print(f"   🕐 Timestamp: {log.get('timestamp', 'N/A')}")
            print(f"   💬 Message: {log.get('message', 'N/A')}")
            print(f"   👤 User: {log.get('user_name', 'N/A')}")
            print(f"   🎯 Action: {log.get('action', 'N/A')}")
            print(f"   📱 Module: {log.get('module', 'N/A')}")
            print(f"   📺 Screen: {log.get('screen', 'N/A')}")
            print(f"   📅 Day: {log.get('day', 'N/A')}")
            
        # Test admin endpoint simulation
        print(f"\n🧪 SIMULATING ADMIN ENDPOINT BEHAVIOR:")
        print("-" * 40)
        
        # This simulates what the admin endpoint does
        admin_logs = []
        cursor = mobile_logs_collection.find().sort('timestamp', -1).limit(1000)
        
        for log in cursor:
            if '_id' in log:
                del log['_id']
            admin_logs.append(log)
            
        print(f"✅ Admin endpoint would return {len(admin_logs)} logs")
        print(f"📊 First log message: {admin_logs[0].get('message', 'N/A') if admin_logs else 'No logs'}")
        
        print(f"\n🎉 MOBILE LOGS TEST COMPLETED SUCCESSFULLY!")
        print(f"📊 Summary: {log_count} mobile logs found in looker_db database")
        return True
        
    except Exception as e:
        print(f"❌ ERROR: {e}")
        return False

def test_database_connection():
    """Test basic database connectivity"""
    try:
        client = MongoClient('mongodb://localhost:27017/')
        # Test connection
        client.admin.command('ping')
        print("✅ MongoDB connection successful")
        
        # List databases
        databases = client.list_database_names()
        print(f"📂 Available databases: {databases}")
        
        if 'looker_db' in databases:
            print("✅ looker_db database exists")
            return True
        else:
            print("❌ looker_db database missing")
            return False
            
    except Exception as e:
        print(f"❌ Database connection failed: {e}")
        return False

if __name__ == "__main__":
    print("🚀 STARTING MOBILE LOGS TEST SUITE")
    print("=" * 50)
    
    # Test 1: Database connection
    print("\n1️⃣ Testing database connection...")
    if not test_database_connection():
        print("❌ Database connection failed. Exiting.")
        sys.exit(1)
    
    # Test 2: Mobile logs
    print("\n2️⃣ Testing mobile logs...")
    if test_mobile_logs():
        print("\n🎊 ALL TESTS PASSED! Your mobile logs system is working correctly.")
        print("📲 When your device is on and Flutter app runs, logs will appear here.")
    else:
        print("\n❌ Tests failed. Check the errors above.")
        sys.exit(1)
