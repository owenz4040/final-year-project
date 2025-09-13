from flask import Flask, request, jsonify
from flask_cors import CORS
from pymongo import MongoClient
import requests
import logging
from dotenv import load_dotenv
from datetime import datetime, timedelta
import os
import json
from logging.handlers import RotatingFileHandler

from search import PlaceSearch
from navigate import Navigation
from obstacle import ObstacleDetector
from registration import registration_bp
from login import login_bp
from useradmin import useradmin_bp
from myplaces import myplaces_bp
from biometrics import biometrics_bp

app = Flask(__name__)
CORS(app)  # Enable CORS for all routes

# Load environment variables
load_dotenv()

# Enhanced Logging Configuration
class StructuredFormatter(logging.Formatter):
    def format(self, record):
        log_entry = {
            'timestamp': datetime.now().isoformat(),
            'level': record.levelname,
            'message': record.getMessage(),
            'module': record.module,
            'function': record.funcName,
            'line': record.lineno,
            'user': getattr(record, 'user', None),
            'ip_address': getattr(record, 'ip_address', None),
            'action': getattr(record, 'action', None),
            'endpoint': getattr(record, 'endpoint', None),
            'status_code': getattr(record, 'status_code', None),
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        }
        return json.dumps(log_entry)

# Configure file logging with rotation
file_handler = RotatingFileHandler('app.log', maxBytes=10*1024*1024, backupCount=10)
file_handler.setFormatter(StructuredFormatter())
file_handler.setLevel(logging.DEBUG)

# Configure console logging
console_handler = logging.StreamHandler()
console_handler.setFormatter(logging.Formatter('%(asctime)s - %(name)s - %(levelname)s - %(message)s'))
console_handler.setLevel(logging.INFO)

# Configure root logger
logging.basicConfig(level=logging.DEBUG, handlers=[file_handler, console_handler])
logger = logging.getLogger(__name__)

# Custom logging functions for structured logging
def log_user_action(action, user_name=None, user_mobile=None, ip_address=None, endpoint=None, status_code=None, message=None):
    """Log user actions with structured data"""
    extra = {
        'user': f"{user_name}({user_mobile})" if user_name and user_mobile else None,
        'ip_address': ip_address,
        'action': action,
        'endpoint': endpoint,
        'status_code': status_code
    }
    logger.info(message or f"User action: {action}", extra=extra)

def log_system_event(event_type, message, level=logging.INFO):
    """Log system events"""
    extra = {
        'action': event_type,
        'endpoint': 'system'
    }
    logger.log(level, message, extra=extra)

# Connect to MongoDB
try:
    client = MongoClient(os.getenv('MONGO_URI', 'mongodb://localhost:27017/'))
    db = client['looker_db']
    collection = db['locations']
    log_system_event('database_connection', "Connected to MongoDB successfully")
except Exception as e:
    log_system_event('database_error', f"Failed to connect to MongoDB: {str(e)}", logging.ERROR)
    raise

# Initialize helper classes
try:
    place_search = PlaceSearch()
    navigation = Navigation()
    obstacle_detector = ObstacleDetector()
    log_system_event('initialization', "Helper classes initialized successfully")
except Exception as e:
    log_system_event('initialization_error', f"Failed to initialize helper classes: {str(e)}", logging.ERROR)
    raise

app.register_blueprint(registration_bp)
app.register_blueprint(login_bp)
app.register_blueprint(useradmin_bp)
app.register_blueprint(myplaces_bp)
app.register_blueprint(biometrics_bp)
log_system_event('blueprints', "All blueprints registered successfully")

@app.route('/command', methods=['POST'])
def handle_command():
    data = request.get_json()
    ip_address = request.remote_addr
    
    command = data.get('command')
    latitude = data.get('latitude')
    longitude = data.get('longitude')
    name = data.get('name')
    mobile_number = data.get('mobile_number')
    
    log_user_action(
        action='command_request',
        user_name=name,
        user_mobile=mobile_number,
        ip_address=ip_address,
        endpoint='/command',
        message=f"Command received: {command}"
    )

    if command == 'navigation' and latitude is not None and longitude is not None and name and mobile_number:
        try:
            # Save to MongoDB with user info
            location_data = {
                'name': name,
                'mobile_number': mobile_number,
                'latitude': latitude,
                'longitude': longitude,
                'timestamp': datetime.utcnow()
            }
            result = collection.insert_one(location_data)
            
            log_user_action(
                action='location_stored',
                user_name=name,
                user_mobile=mobile_number,
                ip_address=ip_address,
                endpoint='/command',
                status_code=200,
                message=f"Location stored with ID: {result.inserted_id}"
            )

            # Call Google Maps Geocoding API
            api_key = os.getenv('GOOGLE_MAPS_API_KEY')
            geocode_url = (
                f"https://maps.googleapis.com/maps/api/geocode/json?"
                f"latlng={latitude},{longitude}&key={api_key}"
            )
            response = requests.get(geocode_url)
            geocode_data = response.json()

            if geocode_data['status'] == 'OK':
                address = None
                for result in geocode_data['results']:
                    types = result.get('types', [])
                    formatted_address = result['formatted_address']
                    if 'route' in types:
                        address = formatted_address
                        break
                    elif ('point_of_interest' in types or 'establishment' in types) and not formatted_address.startswith('JQ27'):
                        address = formatted_address
                        break
                    elif 'locality' in types or 'neighborhood' in types:
                        address = formatted_address
                        break
                if not address and geocode_data['results']:
                    address = geocode_data['results'][0]['formatted_address']

                log_user_action(
                    action='geocoding_success',
                    user_name=name,
                    user_mobile=mobile_number,
                    ip_address=ip_address,
                    endpoint='/command',
                    status_code=200,
                    message=f"Address fetched: {address}"
                )
                
                return jsonify({
                    'status': 'success',
                    'command': command,
                    'latitude': latitude,
                    'longitude': longitude,
                    'address': address
                })
            else:
                log_user_action(
                    action='geocoding_error',
                    user_name=name,
                    user_mobile=mobile_number,
                    ip_address=ip_address,
                    endpoint='/command',
                    status_code=500,
                    message=f"Geocoding API error: {geocode_data['status']}"
                )
                return jsonify({'status': 'error', 'message': 'Geocoding failed'}), 500
                
        except Exception as e:
            log_user_action(
                action='navigation_error',
                user_name=name,
                user_mobile=mobile_number,
                ip_address=ip_address,
                endpoint='/command',
                status_code=500,
                message=f"Navigation command failed: {str(e)}"
            )
            return jsonify({'status': 'error', 'message': f'Navigation failed: {str(e)}'}), 500

    elif command == 'obstacle_detection':
        log_user_action(
            action='obstacle_detection_request',
            user_name=name,
            user_mobile=mobile_number,
            ip_address=ip_address,
            endpoint='/command',
            status_code=200,
            message="Obstacle detection command received"
        )
        return jsonify({'status': 'success', 'command': command})

    else:
        log_user_action(
            action='invalid_command',
            user_name=name,
            user_mobile=mobile_number,
            ip_address=ip_address,
            endpoint='/command',
            status_code=400,
            message=f"Invalid command or missing coordinates: {command}"
        )
        return jsonify({'status': 'error', 'message': 'Invalid command or missing coordinates'}), 400

@app.route('/search', methods=['GET'])
def get_search():
    query = request.args.get('query')
    name = request.args.get('name')
    mobile_number = request.args.get('mobile_number')
    ip_address = request.remote_addr
    
    log_user_action(
        action='search_request',
        user_name=name,
        user_mobile=mobile_number,
        ip_address=ip_address,
        endpoint='/search',
        message=f"Search query: {query}"
    )
    
    response, status_code = place_search.search(query)
    
    # Store search history with user info if user is provided
    if name and mobile_number and query:
        try:
            db['search_history'].insert_one({
                'name': name,
                'mobile_number': mobile_number,
                'query': query,
                'timestamp': datetime.utcnow()
            })
            log_user_action(
                action='search_history_stored',
                user_name=name,
                user_mobile=mobile_number,
                ip_address=ip_address,
                endpoint='/search',
                status_code=status_code,
                message=f"Search history stored for query: {query}"
            )
        except Exception as e:
            log_system_event('search_history_error', f"Failed to store search history: {str(e)}", logging.ERROR)
    
    log_user_action(
        action='search_response',
        user_name=name,
        user_mobile=mobile_number,
        ip_address=ip_address,
        endpoint='/search',
        status_code=status_code,
        message=f"Search completed with status: {status_code}"
    )
    
    return jsonify(response), status_code

@app.route('/place_details', methods=['GET'])
def get_place_details():
    place_id = request.args.get('place_id')
    ip_address = request.remote_addr
    
    log_user_action(
        action='place_details_request',
        ip_address=ip_address,
        endpoint='/place_details',
        message=f"Place details requested for: {place_id}"
    )
    
    response, status_code = place_search.place_details(place_id)
    
    log_user_action(
        action='place_details_response',
        ip_address=ip_address,
        endpoint='/place_details',
        status_code=status_code,
        message=f"Place details response: {status_code}"
    )
    
    return jsonify(response), status_code

@app.route('/navigate', methods=['GET'])
def get_navigation():
    origin_lat = request.args.get('origin_lat')
    origin_lng = request.args.get('origin_lng')
    destination_lat = request.args.get('destination_lat')
    destination_lng = request.args.get('destination_lng')
    destination_place_id = request.args.get('destination_place_id')
    name = request.args.get('name')
    mobile_number = request.args.get('mobile_number')
    ip_address = request.remote_addr
    
    log_user_action(
        action='navigation_request',
        user_name=name,
        user_mobile=mobile_number,
        ip_address=ip_address,
        endpoint='/navigate',
        message=f"Navigation from ({origin_lat},{origin_lng}) to ({destination_lat},{destination_lng})"
    )
    
    response, status_code = navigation.navigate(origin_lat, origin_lng, destination_lat, destination_lng, destination_place_id)

    # Store destination details in myplaces with user info if all info is present and navigation is successful
    if status_code == 200 and response.get('status') == 'success' and destination_lat and destination_lng and name and mobile_number:
        try:
            # Store in myplaces with user info using coordinates
            place_name = request.args.get('destination_address', 'Unknown Destination')
            place_data = {
                'user_name': name,
                'user_mobile': mobile_number,
                'destination_name': place_name,
                'latitude': float(destination_lat),
                'longitude': float(destination_lng)
            }
            db['my_places'].insert_one(place_data)
            
            log_user_action(
                action='place_saved',
                user_name=name,
                user_mobile=mobile_number,
                ip_address=ip_address,
                endpoint='/navigate',
                status_code=200,
                message=f"Place saved: {place_name} at ({destination_lat},{destination_lng})"
            )
        except Exception as e:
            log_system_event('place_save_error', f"Failed to save place: {str(e)}", logging.ERROR)
    
    log_user_action(
        action='navigation_response',
        user_name=name,
        user_mobile=mobile_number,
        ip_address=ip_address,
        endpoint='/navigate',
        status_code=status_code,
        message=f"Navigation completed with status: {status_code}"
    )
    
    return jsonify(response), status_code

@app.route('/obstacle_detection', methods=['POST'])
def handle_obstacle_detection():
    ip_address = request.remote_addr
    
    try:
        if 'image' not in request.files:
            log_user_action(
                action='obstacle_detection_error',
                ip_address=ip_address,
                endpoint='/obstacle_detection',
                status_code=400,
                message="No image provided"
            )
            return jsonify({'status': 'error', 'message': 'No image provided'}), 400
        
        image_file = request.files['image']
        if image_file.filename == '':
            log_user_action(
                action='obstacle_detection_error',
                ip_address=ip_address,
                endpoint='/obstacle_detection',
                status_code=400,
                message="No image selected"
            )
            return jsonify({'status': 'error', 'message': 'No image selected'}), 400
        
        # Read image data
        image_data = image_file.read()
        if not image_data:
            log_user_action(
                action='obstacle_detection_error',
                ip_address=ip_address,
                endpoint='/obstacle_detection',
                status_code=400,
                message="Empty image data"
            )
            return jsonify({'status': 'error', 'message': 'Empty image data'}), 400
        
        # Convert image data to numpy array to get dimensions
        import numpy as np
        import cv2
        nparr = np.frombuffer(image_data, np.uint8)
        image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
        if image is None:
            log_user_action(
                action='obstacle_detection_error',
                ip_address=ip_address,
                endpoint='/obstacle_detection',
                status_code=400,
                message="Invalid image format"
            )
            return jsonify({'status': 'error', 'message': 'Invalid image format'}), 400
        
        image_width = image.shape[1]  # Get image width for distance calculation
        
        log_user_action(
            action='obstacle_detection_request',
            ip_address=ip_address,
            endpoint='/obstacle_detection',
            message=f"Processing obstacle detection for image size: {len(image_data)} bytes, width: {image_width}px"
        )
        
        # Perform obstacle detection with image width for distance calculation
        response, status_code = obstacle_detector.detect_obstacles(image_data, image_width)
        
        log_user_action(
            action='obstacle_detection_response',
            ip_address=ip_address,
            endpoint='/obstacle_detection',
            status_code=status_code,
            message=f"Obstacle detection completed with {len(response.get('obstacles', []))} objects detected"
        )
        
        return jsonify(response), status_code
        
    except Exception as e:
        log_user_action(
            action='obstacle_detection_error',
            ip_address=ip_address,
            endpoint='/obstacle_detection',
            status_code=500,
            message=f"Server error: {str(e)}"
        )
        return jsonify({'status': 'error', 'message': f'Server error: {str(e)}'}), 500

@app.route('/logs/mobile', methods=['POST'])
def receive_mobile_log():
    """Endpoint to receive logs from the mobile Flutter app"""
    try:
        data = request.get_json()
        if not data:
            return jsonify({'status': 'error', 'message': 'No data provided'}), 400
        
        # Extract log information
        action = data.get('action', 'unknown')
        message = data.get('message', '')
        log_type = data.get('log_type', 'mobile')
        user_id = data.get('user_id')
        user_name = data.get('user_name')
        device_info = data.get('device_info', '')
        app_version = data.get('app_version', '')
        screen = data.get('screen', '')
        metadata = data.get('metadata', {})
        
        # Create log entry
        log_entry = {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': message,
            'module': 'mobile_app',
            'function': action,
            'line': 0,
            'user': user_name,
            'user_id': user_id,
            'ip_address': request.remote_addr,
            'action': action,
            'endpoint': '/logs/mobile',
            'status_code': 200,
            'log_type': log_type,
            'device_info': device_info,
            'app_version': app_version,
            'screen': screen,
            'metadata': metadata,
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        }
        
        # Write to log file
        app.logger.info(json.dumps(log_entry))
        
        # Also store in MongoDB for real-time access
        try:
            db = client['looker_db']  # Use the same database as the rest of the app
            logs_collection = db['mobile_logs']
            logs_collection.insert_one(log_entry)
            
            # If this is a location update, also store in locations collection
            if action == 'location_update' and metadata:
                latitude = metadata.get('latitude')
                longitude = metadata.get('longitude')
                
                if latitude is not None and longitude is not None:
                    location_data = {
                        'name': user_name,
                        'mobile_number': user_id,
                        'timestamp': log_entry['timestamp'],
                        'latitude': float(latitude),
                        'longitude': float(longitude),
                        'address': metadata.get('address', 'Unknown location'),
                        'accuracy': metadata.get('accuracy'),
                        'source': metadata.get('source', 'mobile_app'),
                        'context': metadata.get('context', 'automatic')
                    }
                    
                    locations_collection = db['locations']
                    # Update or insert location (upsert based on user)
                    locations_collection.replace_one(
                        {'name': user_name, 'mobile_number': user_id},
                        location_data,
                        upsert=True
                    )
                    
        except Exception as db_error:
            app.logger.error(f"Failed to store mobile log in MongoDB: {db_error}")
        
        return jsonify({'status': 'success', 'message': 'Log received'}), 200
        
    except Exception as e:
        app.logger.error(f"Error receiving mobile log: {e}")
        return jsonify({'status': 'error', 'message': f'Server error: {str(e)}'}), 500

@app.route('/admin/mobile_logs', methods=['GET'])
def get_mobile_logs():
    """Temporary endpoint to get mobile app logs for testing"""
    try:
        logs = []
        
        # Get mobile app logs from MongoDB
        db = client['looker_db']  # Use the same database as the rest of the app
        mobile_logs_collection = db['mobile_logs']
        mobile_logs_cursor = mobile_logs_collection.find().sort('timestamp', -1).limit(100)
        
        for log in mobile_logs_cursor:
            # Convert ObjectId to string for JSON serialization
            if '_id' in log:
                del log['_id']
            logs.append(log)
        
        return jsonify({
            'status': 'success',
            'logs': logs,
            'total_count': len(logs)
        }), 200
        
    except Exception as e:
        return jsonify({'status': 'error', 'message': f'Error: {str(e)}'}), 500

if __name__ == '__main__':
    log_system_event('server_start', "Starting backend server on 0.0.0.0:8080")
    app.run(host='0.0.0.0', port=8080, debug=True)
