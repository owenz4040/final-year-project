from flask import Blueprint, request, jsonify
from pymongo import MongoClient

user_bp = Blueprint('user', __name__)
client = MongoClient()
db = client['looker_db']

@user_bp.route('/register', methods=['POST'])
def register():
    data = request.get_json()
    name = data.get('name')
    mobile = data.get('mobile_number')
    password = data.get('password')
    
    # Check if user already exists
    if db.users.find_one({'mobile_number': mobile}):
        return jsonify({'status': 'error', 'message': 'User already exists'}), 400
    
    # Create new user
    db.users.insert_one({
        'name': name,
        'mobile_number': mobile,
        'password': password  # In production, make sure to hash the password
    })
    return jsonify({'status': 'success', 'message': 'User registered'})

@user_bp.route('/login', methods=['POST'])
def login():
    data = request.get_json()
    mobile = data.get('mobile_number')
    password = data.get('password')
    
    # Check user credentials
    user = db.users.find_one({'mobile_number': mobile, 'password': password})
    if user:
        return jsonify({'status': 'success', 'message': 'Login successful', 'user': {'name': user['name'], 'mobile_number': user['mobile_number']}})
    else:
        return jsonify({'status': 'error', 'message': 'Invalid credentials'}), 401
