from flask import Blueprint, request, jsonify
from pymongo import MongoClient
from bson.objectid import ObjectId
import os

# MongoDB setup (adjust as needed)
mongo_uri = os.environ.get('MONGO_URI', 'mongodb://localhost:27017/')
client = MongoClient(mongo_uri)
db = client['looker_db']  # Use your actual DB name
my_places_collection = db['my_places']

myplaces_bp = Blueprint('myplaces', __name__)

# Helper: Validate place data
def validate_place(data):
    required = ['user_name', 'user_mobile', 'destination_name', 'latitude', 'longitude']
    for field in required:
        if field not in data:
            return False, f"Missing field: {field}"
    return True, None

# Add a new place
@myplaces_bp.route('/myplaces', methods=['POST'])
def add_place():
    data = request.get_json()
    valid, error = validate_place(data)
    if not valid:
        return jsonify({'error': error}), 400
    place = {
        'user_name': data['user_name'],
        'user_mobile': data['user_mobile'],
        'destination_name': data['destination_name'],
        'latitude': data['latitude'],
        'longitude': data['longitude']
    }
    result = my_places_collection.insert_one(place)
    return jsonify({'message': 'Place added', 'place_id': str(result.inserted_id)}), 201

# Get all places for a user
@myplaces_bp.route('/myplaces', methods=['GET'])
def get_places():
    user_name = request.args.get('user_name')
    user_mobile = request.args.get('user_mobile')
    if not user_name or not user_mobile:
        return jsonify({'error': 'user_name and user_mobile are required as query params'}), 400
    # Case-insensitive search for user_name
    places = list(my_places_collection.find({'user_name': {"$regex": f"^{user_name}$", "$options": "i"}, 'user_mobile': user_mobile}))
    for p in places:
        p['_id'] = str(p['_id'])
    return jsonify({'places': places}), 200 