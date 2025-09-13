#!/usr/bin/env python3
"""
Simple backend server without MongoDB dependency for testing
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
import logging
import os

app = Flask(__name__)
CORS(app)

# Simple in-memory user storage for testing
users_db = {}

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

@app.route('/', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        'status': 'success',
        'message': 'Looker Backend Server is running',
        'version': '1.0.0',
        'database': 'in-memory (testing mode)',
        'endpoints': ['/register', '/login', '/health']
    }), 200

@app.route('/register', methods=['POST'])
def register():
    """Simple registration without MongoDB"""
    try:
        data = request.get_json()
        name = data.get('name')
        mobile_number = data.get('mobile_number')
        
        if not name or not mobile_number:
            return jsonify({'status': 'error', 'message': 'Name and mobile number required'}), 400
        
        # Create user key (case-insensitive)
        user_key = f"{name.lower()}:{mobile_number}"
        
        # Check if user already exists
        if user_key in users_db:
            return jsonify({'status': 'error', 'message': 'User already exists'}), 409
        
        # Store user
        users_db[user_key] = {
            'name': name,
            'mobile_number': mobile_number
        }
        
        logger.info(f"User registered: {name} ({mobile_number})")
        return jsonify({
            'status': 'success',
            'message': 'User registered successfully'
        }), 200
        
    except Exception as e:
        logger.error(f"Registration error: {e}")
        return jsonify({'status': 'error', 'message': f'Registration failed: {str(e)}'}), 500

@app.route('/login', methods=['POST'])
def login():
    """Simple login without MongoDB"""
    try:
        data = request.get_json()
        name = data.get('name')
        mobile_number = data.get('mobile_number')
        
        if not name or not mobile_number:
            return jsonify({'status': 'error', 'message': 'Name and mobile number are required'}), 400
        
        # Create user key (case-insensitive)
        user_key = f"{name.lower()}:{mobile_number}"
        
        # Check if user exists
        if user_key in users_db:
            user = users_db[user_key]
            logger.info(f"User login successful: {name} ({mobile_number})")
            return jsonify({
                'status': 'success',
                'message': 'Login successful',
                'user': {
                    'name': user['name'],
                    'mobile_number': user['mobile_number']
                }
            }), 200
        else:
            logger.warning(f"Login failed - user not found: {name} ({mobile_number})")
            return jsonify({'status': 'error', 'message': 'Invalid credentials'}), 401
            
    except Exception as e:
        logger.error(f"Login error: {e}")
        return jsonify({'status': 'error', 'message': f'Login failed: {str(e)}'}), 500

@app.route('/users', methods=['GET'])
def list_users():
    """List all registered users"""
    return jsonify({
        'status': 'success',
        'users': list(users_db.values()),
        'count': len(users_db)
    }), 200

if __name__ == '__main__':
    print("=" * 50)
    print("🚀 Starting Looker Backend Server (Test Mode)")
    print("=" * 50)
    print("📍 Server will run on: http://0.0.0.0:8080")
    print("🔧 Mode: In-memory database (no MongoDB required)")
    print("📋 Available endpoints:")
    print("   GET  /         - Health check")
    print("   POST /register - User registration")
    print("   POST /login    - User login")
    print("   GET  /users    - List all users")
    print("=" * 50)
    
    app.run(host='0.0.0.0', port=8080, debug=True)
