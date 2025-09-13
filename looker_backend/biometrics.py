from flask import Blueprint, request, jsonify
from usermodel import create_user, find_user
from pymongo import MongoClient
import os
from dotenv import load_dotenv

load_dotenv()

biometrics_bp = Blueprint('biometrics', __name__)

client = MongoClient(os.getenv('MONGO_URI', 'mongodb://localhost:27017/'))
db = client['looker_db']

@biometrics_bp.route('/register', methods=['POST'])
def register():
    try:
        data = request.get_json()
        name = data.get('name')
        mobile_number = data.get('mobile_number')
        selfie_image = data.get('selfie_image')  # Optional selfie image (base64)
        if not name or not mobile_number:
            return jsonify({'status': 'error', 'message': 'Name and mobile number are required'}), 400
        if find_user(name, mobile_number):
            return jsonify({'status': 'error', 'message': 'User already exists'}), 409
        if create_user(name, mobile_number):
            # Store selfie image if provided (case-insensitive for name)
            if selfie_image:
                db['users'].update_one(
                    {'name': {"$regex": f"^{name}$", "$options": "i"}, 'mobile_number': mobile_number},
                    {'$set': {'selfie_image': selfie_image}},
                    upsert=True
                )
            return jsonify({'status': 'success', 'message': 'User registered successfully'}), 200
        else:
            return jsonify({'status': 'error', 'message': 'Failed to create user'}), 500
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Registration failed: {str(e)}'}), 500

@biometrics_bp.route('/login', methods=['POST'])
def login():
    try:
        data = request.get_json()
        name = data.get('name')
        mobile_number = data.get('mobile_number')
        if not name or not mobile_number:
            return jsonify({'status': 'error', 'message': 'Name and mobile number are required'}), 400
        user = find_user(name, mobile_number)
        if user:
            return jsonify({'status': 'success', 'message': 'Login successful', 'user': {'name': user['name'], 'mobile_number': user['mobile_number']}}), 200
        else:
            return jsonify({'status': 'error', 'message': 'Invalid credentials'}), 401
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Login failed: {str(e)}'}), 500 