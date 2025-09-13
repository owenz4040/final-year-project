from flask import Blueprint, request, jsonify
from usermodel import create_user
from ultralytics import YOLO
import cv2
import numpy as np
import base64
import os
from pymongo import MongoClient
from dotenv import load_dotenv
import face_recognition
import pickle

load_dotenv()

registration_bp = Blueprint('registration', __name__)

# Initialize MongoDB connection for face encodings
client = MongoClient(os.getenv('MONGO_URI', 'mongodb://localhost:27017/'))
db = client['looker_db']
face_encodings_collection = db['face_encodings']

# Initialize YOLO model for face detection
try:
    face_model = YOLO('yolov8n-face.pt')
except:
    # If face model not available, use general YOLO model
    face_model = YOLO('yolov8n.pt')

def encode_face_image(image_data):
    """Encode face image to base64 and extract face encoding"""
    try:
        # Decode base64 image
        image_bytes = base64.b64decode(image_data.split(',')[1] if ',' in image_data else image_data)
        nparr = np.frombuffer(image_bytes, np.uint8)
        image = cv2.imdecode(nparr, cv2.IMREAD_COLOR)

        # Resize image for faster processing (max width 400px)
        max_width = 400
        if image.shape[1] > max_width:
            scale = max_width / image.shape[1]
            image = cv2.resize(image, (max_width, int(image.shape[0] * scale)))

        # Convert BGR to RGB
        rgb_image = cv2.cvtColor(image, cv2.COLOR_BGR2RGB)
        
        # Detect faces using YOLO
        results = face_model(rgb_image)
        
        if len(results) == 0 or len(results[0].boxes) == 0:
            return None, "No face detected in the image"
        
        # Get the first detected face
        boxes = results[0].boxes
        if len(boxes) == 0:
            return None, "No face detected in the image"
        
        # Get face coordinates
        box = boxes[0]
        x1, y1, x2, y2 = int(box.xyxy[0][0]), int(box.xyxy[0][1]), int(box.xyxy[0][2]), int(box.xyxy[0][3])
        
        # Extract face region
        face_image = rgb_image[y1:y2, x1:x2]
        
        # Encode face using face_recognition library
        face_encodings = face_recognition.face_encodings(face_image)
        
        if len(face_encodings) == 0:
            return None, "Could not encode face features"
        
        face_encoding = face_encodings[0]
        
        # Convert face encoding to bytes for MongoDB storage
        face_encoding_bytes = pickle.dumps(face_encoding)
        
        return face_encoding_bytes, None
        
    except Exception as e:
        return None, f"Error processing image: {str(e)}"

@registration_bp.route('/register', methods=['POST'])
def register():
    data = request.get_json()
    name = data.get('name')
    mobile_number = data.get('mobile_number')
    face_image = data.get('face_image')  # Optional face image
    
    if not name or not mobile_number:
        return jsonify({'status': 'error', 'message': 'Name and mobile number required'}), 400
    
    # Create user in main collection
    if create_user(name, mobile_number):
        # If face image is provided, store face encoding
        if face_image:
            face_encoding, error = encode_face_image(face_image)
            if error:
                return jsonify({
                    'status': 'success', 
                    'message': 'User registered successfully, but face image could not be processed: ' + error
                }), 200
            
            # Store face encoding and image in separate collection
            face_data = {
                'name': name,
                'mobile_number': mobile_number,
                'face_encoding': face_encoding,
                'face_image': face_image,  # Store the base64 image string
                'created_at': face_encodings_collection.find_one({}, {'_id': 0})
            }
            face_encodings_collection.insert_one(face_data)

            # Also update the users collection with the face image
            db['users'].update_one(
                {'name': name, 'mobile_number': mobile_number},
                {'$set': {'face_image': face_image}},
                upsert=True
            )
            
            return jsonify({
                'status': 'success', 
                'message': 'User registered successfully with face recognition'
            }), 200
        else:
            return jsonify({'status': 'success', 'message': 'User registered successfully'}), 200
    else:
        return jsonify({'status': 'error', 'message': 'User already exists'}), 409 