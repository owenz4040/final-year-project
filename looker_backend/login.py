from flask import Blueprint, request, jsonify
from usermodel import find_user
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

login_bp = Blueprint('login', __name__)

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
        
        return face_encoding, None
        
    except Exception as e:
        return None, f"Error processing image: {str(e)}"

def compare_faces(face_encoding1, face_encoding2, tolerance=0.6):
    """Compare two face encodings and return True if they match"""
    try:
        # Calculate face distance
        face_distance = face_recognition.face_distance([face_encoding1], face_encoding2)[0]
        return face_distance <= tolerance
    except Exception as e:
        return False

@login_bp.route('/login', methods=['POST'])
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