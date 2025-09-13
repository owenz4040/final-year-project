from flask import Blueprint, jsonify, request
from usermodel import list_users, get_user_by_name
from pymongo import MongoClient
import os
from dotenv import load_dotenv
from datetime import datetime
import logging
import json

load_dotenv()
client = MongoClient(os.getenv('MONGO_URI', 'mongodb://localhost:27017/'))
db = client['looker_db']

useradmin_bp = Blueprint('useradmin', __name__)

@useradmin_bp.route('/admin/users', methods=['GET'])
def admin_list_users():
    try:
        users = list_users()
        # Add face_image for each user if available
        for user in users:
            name = user.get('name')
            if name:
                # Case-insensitive search for face data
                face_data = db['face_encodings'].find_one({'name': {"$regex": f"^{name}$", "$options": "i"}}, {'_id': 0, 'face_image': 1})
                if face_data and 'face_image' in face_data:
                    user['face_image'] = face_data['face_image']
        
        return jsonify({'status': 'success', 'users': users})
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving users: {str(e)}'}), 500

@useradmin_bp.route('/admin/user', methods=['GET'])
def admin_get_user():
    name = request.args.get('name')
    if not name:
        return jsonify({'status': 'error', 'message': 'Name required'}), 400
    user = get_user_by_name(name)
    if user:
        # Try to get face image from face_encodings collection (case-insensitive)
        face_data = db['face_encodings'].find_one({'name': {"$regex": f"^{name}$", "$options": "i"}}, {'_id': 0, 'face_image': 1})
        if face_data and 'face_image' in face_data:
            user['face_image'] = face_data['face_image']
        return jsonify({'status': 'success', 'user': user})
    else:
        return jsonify({'status': 'error', 'message': 'User not found'}), 404

@useradmin_bp.route('/admin/user/last_location', methods=['GET'])
def admin_get_user_last_location():
    """Get the last known location for a specific user"""
    name = request.args.get('name')
    mobile_number = request.args.get('mobile_number')
    
    if not name or not mobile_number:
        return jsonify({'status': 'error', 'message': 'Name and mobile number required'}), 400
    
    try:
        # First, try to get from locations collection (case-insensitive for name)
        last_location = db['locations'].find_one(
            {'name': {"$regex": f"^{name}$", "$options": "i"}, 'mobile_number': mobile_number},
            {'_id': 0},
            sort=[('timestamp', -1)]
        )
        
        if last_location:
            return jsonify({
                'status': 'success', 
                'last_location': last_location
            })
        
        # If no location found in locations collection, check mobile_logs for location updates (case-insensitive for user_name)
        location_log = db['mobile_logs'].find_one(
            {
                'user_name': {"$regex": f"^{name}$", "$options": "i"},
                'action': {'$in': ['location_update', 'navigation_start', 'search_location']},
                'metadata.latitude': {'$exists': True},
                'metadata.longitude': {'$exists': True}
            },
            {'_id': 0},
            sort=[('timestamp', -1)]
        )
        
        if location_log:
            # Create a location object from the log data
            location_data = {
                'name': name,
                'mobile_number': mobile_number,
                'timestamp': location_log.get('timestamp'),
                'latitude': location_log.get('metadata', {}).get('latitude'),
                'longitude': location_log.get('metadata', {}).get('longitude'),
                'address': location_log.get('metadata', {}).get('address', 'Unknown location'),
                'accuracy': location_log.get('metadata', {}).get('accuracy'),
                'source': 'mobile_app_log'
            }
            
            return jsonify({
                'status': 'success',
                'last_location': location_data
            })
        
        # No location found anywhere
        return jsonify({
            'status': 'success',
            'last_location': None,
            'message': 'No location data found for this user'
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving location: {str(e)}'}), 500

@useradmin_bp.route('/admin/user', methods=['DELETE'])
def admin_delete_user():
    data = request.get_json()
    name = data.get('name')
    mobile_number = data.get('mobile_number')
    
    if not name or not mobile_number:
        return jsonify({'status': 'error', 'message': 'Name and mobile number required'}), 400
    
    try:
        # Delete user from users collection (case-insensitive for name)
        result = db['users'].delete_one({'name': {"$regex": f"^{name}$", "$options": "i"}, 'mobile_number': mobile_number})
        
        # Delete user's locations (case-insensitive for name)
        db['locations'].delete_many({'name': {"$regex": f"^{name}$", "$options": "i"}, 'mobile_number': mobile_number})
        
        # Delete user's search history (case-insensitive for name)
        db['search_history'].delete_many({'name': {"$regex": f"^{name}$", "$options": "i"}, 'mobile_number': mobile_number})
        
        # Delete user's my places (case-insensitive for user_name)
        db['my_places'].delete_many({'user_name': {"$regex": f"^{name}$", "$options": "i"}, 'user_mobile': mobile_number})
        
        if result.deleted_count > 0:
            return jsonify({'status': 'success', 'message': 'User deleted successfully'})
        else:
            return jsonify({'status': 'error', 'message': 'User not found'}), 404
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error deleting user: {str(e)}'}), 500

@useradmin_bp.route('/admin/logs', methods=['GET'])
def admin_get_logs():
    try:
        limit = int(request.args.get('limit', '1000'))
        logs = []
        
        # Get mobile app logs from MongoDB ONLY (from your existing looker_db database)
        try:
            mobile_logs_collection = db['mobile_logs']
            mobile_logs_cursor = mobile_logs_collection.find().sort('timestamp', -1).limit(limit)
            for log in mobile_logs_cursor:
                # Convert ObjectId to string for JSON serialization
                if '_id' in log:
                    del log['_id']
                logs.append(log)
                
            print(f"Found {len(logs)} mobile logs in your looker_db database")
            
        except Exception as e:
            print(f"Error reading mobile logs from MongoDB: {e}")
            return jsonify({'status': 'error', 'message': f'Error accessing mobile logs: {str(e)}'}), 500
        
        return jsonify({
            'status': 'success',
            'logs': logs,
            'total': len(logs)
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving logs: {str(e)}'}), 500

@useradmin_bp.route('/admin/mobile_logs', methods=['GET'])
def get_mobile_logs():
    """Get only mobile app logs from MongoDB"""
    try:
        limit = int(request.args.get('limit', '1000'))
        logs = []
        
        # Get mobile app logs from MongoDB
        mobile_logs_collection = db['mobile_logs']
        mobile_logs_cursor = mobile_logs_collection.find().sort('timestamp', -1).limit(limit)
        
        for log in mobile_logs_cursor:
            # Convert ObjectId to string for JSON serialization
            if '_id' in log:
                del log['_id']
            logs.append(log)
        
        return jsonify({
            'status': 'success',
            'logs': logs,
            'total': len(logs)
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving mobile logs: {str(e)}'}), 500

@useradmin_bp.route('/admin/search_history', methods=['GET'])
def admin_get_search_history():
    try:
        search_history = list(db['search_history'].find({}, {'_id': 0}).sort('timestamp', -1).limit(100))
        return jsonify({'status': 'success', 'search_history': search_history})
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving search history: {str(e)}'}), 500

@useradmin_bp.route('/admin/user/search_history', methods=['GET'])
def admin_get_user_search_history():
    """Get search history for a specific user"""
    name = request.args.get('name')
    mobile_number = request.args.get('mobile_number')
    
    if not name:
        return jsonify({'status': 'error', 'message': 'Name required'}), 400
    
    try:
        # Search in mobile_logs for search-related activities
        search_logs = list(db['mobile_logs'].find(
            {
                'user_name': name,
                'action': {'$in': ['search_location', 'search_query', 'voice_search', 'location_search']}
            },
            {'_id': 0}
        ).sort('timestamp', -1).limit(100))
        
        # Also check if there's a dedicated search_history collection
        dedicated_search = list(db['search_history'].find(
            {'name': name},
            {'_id': 0}
        ).sort('timestamp', -1).limit(100))
        
        # Combine and format search history
        search_history = []
        
        # Add from mobile logs
        for log in search_logs:
            search_entry = {
                'query': log.get('metadata', {}).get('search_query', 
                        log.get('metadata', {}).get('query', 
                        log.get('details', 'Search performed'))),
                'timestamp': log.get('timestamp'),
                'action': log.get('action'),
                'source': 'mobile_app'
            }
            # Add location if available
            if 'latitude' in log.get('metadata', {}):
                search_entry['location'] = {
                    'latitude': log['metadata']['latitude'],
                    'longitude': log['metadata']['longitude'],
                    'address': log['metadata'].get('address', 'Unknown location')
                }
            search_history.append(search_entry)
        
        # Add from dedicated collection
        for search in dedicated_search:
            search_history.append(search)
        
        # Sort by timestamp
        search_history.sort(key=lambda x: str(x.get('timestamp', '')), reverse=True)
        
        return jsonify({
            'status': 'success', 
            'search_history': search_history,
            'total': len(search_history)
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving user search history: {str(e)}'}), 500

@useradmin_bp.route('/admin/locations', methods=['GET'])
def admin_get_locations():
    try:
        locations = list(db['locations'].find({}, {'_id': 0}).sort('timestamp', -1).limit(100))
        return jsonify({'status': 'success', 'locations': locations})
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving locations: {str(e)}'}), 500

@useradmin_bp.route('/admin/user/locations', methods=['GET'])
def admin_get_user_locations():
    """Get location history for a specific user"""
    name = request.args.get('name')
    mobile_number = request.args.get('mobile_number')
    
    if not name:
        return jsonify({'status': 'error', 'message': 'Name required'}), 400
    
    try:
        # Get locations from locations collection
        user_locations = list(db['locations'].find(
            {'name': name},
            {'_id': 0}
        ).sort('timestamp', -1).limit(100))
        
        # Get location data from mobile logs as backup
        location_logs = list(db['mobile_logs'].find(
            {
                'user_name': name,
                'metadata.latitude': {'$exists': True},
                'metadata.longitude': {'$exists': True}
            },
            {'_id': 0}
        ).sort('timestamp', -1).limit(100))
        
        # Combine location history
        locations = []
        
        # Add from locations collection
        for loc in user_locations:
            locations.append(loc)
        
        # Add from mobile logs if not already present
        existing_timestamps = {loc.get('timestamp') for loc in locations}
        for log in location_logs:
            if log.get('timestamp') not in existing_timestamps:
                location_entry = {
                    'name': name,
                    'mobile_number': mobile_number,
                    'timestamp': log.get('timestamp'),
                    'latitude': log['metadata']['latitude'],
                    'longitude': log['metadata']['longitude'],
                    'address': log['metadata'].get('address', 'Unknown location'),
                    'accuracy': log['metadata'].get('accuracy'),
                    'source': 'mobile_app_log',
                    'action': log.get('action', 'location_update')
                }
                locations.append(location_entry)
        
        # Sort by timestamp
        locations.sort(key=lambda x: str(x.get('timestamp', '')), reverse=True)
        
        return jsonify({
            'status': 'success', 
            'locations': locations,
            'total': len(locations)
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving user locations: {str(e)}'}), 500

@useradmin_bp.route('/admin/my_places', methods=['GET'])
def admin_get_my_places():
    try:
        my_places = list(db['my_places'].find({}, {'_id': 0}).sort('created_at', -1).limit(100))
        return jsonify({'status': 'success', 'my_places': my_places})
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving my places: {str(e)}'}), 500

@useradmin_bp.route('/admin/user/myplaces', methods=['GET'])
def admin_get_user_my_places():
    """Get saved places for a specific user"""
    name = request.args.get('name')
    mobile_number = request.args.get('mobile_number')
    
    if not name:
        return jsonify({'status': 'error', 'message': 'Name required'}), 400
    
    try:
        # Get saved places from my_places collection
        # Check both field name patterns: test data uses 'name', real app uses 'user_name'
        user_places = list(db['my_places'].find(
            {'$or': [
                {'name': name},  # Test data format
                {'user_name': name}  # Real Flutter app format
            ]},
            {'_id': 0}
        ).sort('created_at', -1).limit(100))
        
        # Also check mobile logs for saved place activities
        place_logs = list(db['mobile_logs'].find(
            {
                'user_name': name,
                'action': {'$in': ['save_place', 'add_favorite', 'bookmark_location', 'save_location']}
            },
            {'_id': 0}
        ).sort('timestamp', -1).limit(100))
        
        # Combine saved places
        my_places = []
        
        # Add from my_places collection
        for place in user_places:
            # Normalize field names - handle both test data and real app formats
            place_name = place.get('place_name', place.get('destination_name', 'Unknown Place'))
            address = place.get('address', '')
            latitude = place.get('latitude')
            longitude = place.get('longitude')
            
            # If no address but we have coordinates, create a descriptive address
            if not address and latitude and longitude:
                address = f"{place_name} (Lat: {latitude:.4f}, Lng: {longitude:.4f})"
            elif not address:
                address = place_name if place_name != 'Unknown Place' else 'Unknown address'
            
            normalized_place = {
                'name': place.get('name', place.get('user_name', name)),
                'mobile_number': place.get('mobile_number', place.get('user_mobile', mobile_number)),
                'place_name': place_name,
                'address': address,
                'latitude': latitude,
                'longitude': longitude,
                'created_at': place.get('created_at'),
                'source': place.get('source', 'collection')
            }
            my_places.append(normalized_place)
        
        # Add from mobile logs
        existing_places = {place.get('place_name', '') for place in my_places}
        for log in place_logs:
            place_name = log.get('metadata', {}).get('place_name', 
                        log.get('metadata', {}).get('location_name',
                        log.get('details', 'Saved Place')))
            
            if place_name not in existing_places:
                # Get coordinates and address from metadata
                metadata = log.get('metadata', {})
                latitude = metadata.get('latitude')
                longitude = metadata.get('longitude')
                address = metadata.get('address', '')
                
                # If no address but we have coordinates, create descriptive address
                if not address and latitude and longitude:
                    address = f"{place_name} (Lat: {latitude:.4f}, Lng: {longitude:.4f})"
                elif not address:
                    address = place_name if place_name != 'Saved Place' else 'Unknown address'
                
                place_entry = {
                    'name': name,
                    'mobile_number': mobile_number,
                    'place_name': place_name,
                    'created_at': log.get('timestamp'),
                    'source': 'mobile_app',
                    'address': address,
                    'latitude': latitude,
                    'longitude': longitude
                }
                
                my_places.append(place_entry)
                existing_places.add(place_name)
        
        # Sort by created_at/timestamp
        my_places.sort(key=lambda x: str(x.get('created_at', x.get('timestamp', ''))), reverse=True)
        
        return jsonify({
            'status': 'success', 
            'my_places': my_places,
            'total': len(my_places)
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error retrieving user saved places: {str(e)}'}), 500

@useradmin_bp.route('/admin/logs', methods=['DELETE'])
def admin_delete_logs():
    """Delete all mobile logs or specific logs"""
    try:
        # Check if specific log IDs are provided
        data = request.get_json()
        
        if data and 'log_ids' in data:
            # Delete specific logs by timestamp (since we removed _id)
            log_timestamps = data['log_ids']
            result = db['mobile_logs'].delete_many({'timestamp': {'$in': log_timestamps}})
            deleted_count = result.deleted_count
            message = f'Deleted {deleted_count} specific logs'
        else:
            # Delete all mobile logs
            result = db['mobile_logs'].delete_many({})
            deleted_count = result.deleted_count
            message = f'Deleted all {deleted_count} mobile logs'
        
        return jsonify({
            'status': 'success', 
            'message': message,
            'deleted_count': deleted_count
        })
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error deleting logs: {str(e)}'}), 500
