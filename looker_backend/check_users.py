from pymongo import MongoClient

# Connect to database
client = MongoClient('mongodb://localhost:27017/')
db = client['looker_db']

# Get users
users = list(db['users'].find({}, {'_id': 0}))
print('Users in database:')
for user in users:
    name = user.get('name', 'Unknown')
    mobile = user.get('mobile', 'No mobile')
    print(f'- Name: {name}, Mobile: {mobile}')

print(f'\nTotal users: {len(users)}')
