from pymongo import MongoClient

# Connect to your existing looker_db database
client = MongoClient('mongodb://localhost:27017/')
db = client['looker_db']

# Check mobile logs
logs = list(db['mobile_logs'].find())
print(f"Current mobile logs in your looker_db database: {len(logs)}")

for i, log in enumerate(logs):
    print(f"\nLog {i+1}:")
    print(f"  Timestamp: {log.get('timestamp', 'no timestamp')}")
    print(f"  Message: {log.get('message', 'no message')}")
    print(f"  User: {log.get('user_name', 'no user')}")
    print(f"  Action: {log.get('action', 'no action')}")
    print(f"  Module: {log.get('module', 'no module')}")
