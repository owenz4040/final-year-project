import logging
import cv2
import numpy as np
from ultralytics import YOLO
import os
import math

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class ObstacleDetector:
    def __init__(self, model_path='best.pt'):
        """Initialize YOLO model."""
        try:
            if not os.path.exists(model_path):
                logger.error(f"YOLO model not found at {model_path}")
                raise FileNotFoundError(f"YOLO model not found at {model_path}")
            self.model = YOLO(model_path)
            logger.info(f"YOLO model loaded successfully from {model_path}")
            
            # Camera parameters for distance estimation
            # These are typical values for smartphone cameras - can be calibrated for better accuracy
            self.focal_length_pixels = 800  # Typical focal length in pixels
            self.real_object_heights = {
                'person': 1.7,      # Average human height in meters
                'car': 1.5,         # Average car height in meters
                'truck': 3.0,       # Average truck height in meters
                'bus': 3.5,         # Average bus height in meters
                'bicycle': 1.1,     # Average bicycle height in meters
                'motorcycle': 1.3,  # Average motorcycle height in meters
                'chair': 0.9,       # Average chair height in meters
                'table': 0.8,       # Average table height in meters
                'dog': 0.6,         # Average dog height in meters
                'cat': 0.3,         # Average cat height in meters
            }
            
        except Exception as e:
            logger.error(f"Error loading YOLO model: {str(e)}")
            raise

    def estimate_distance(self, bbox_height, object_class):
        """Estimate distance to object using pinhole camera model."""
        try:
            real_height = self.real_object_heights.get(object_class, 1.0)  # Default 1 meter
            # Distance = (Real Height * Focal Length) / Object Height in pixels
            distance = (real_height * self.focal_length_pixels) / bbox_height
            return max(0.5, min(distance, 50.0))  # Clamp between 0.5m and 50m
        except:
            return 2.0  # Default distance if calculation fails

    def calculate_direction_angle(self, bbox_center_x, image_width):
        """Calculate the angle in degrees from camera center to object."""
        try:
            # Camera center
            center_x = image_width / 2
            
            # Horizontal field of view for typical smartphone camera (about 60-70 degrees)
            horizontal_fov = 65.0  # degrees
            
            # Calculate angle offset from center
            pixel_offset = bbox_center_x - center_x
            max_pixel_offset = image_width / 2
            
            # Convert pixel offset to angle
            angle_offset = (pixel_offset / max_pixel_offset) * (horizontal_fov / 2)
            
            return round(angle_offset, 1)
        except:
            return 0.0

    def get_avoidance_direction(self, angle_offset):
        """Get avoidance direction based on object position."""
        if angle_offset > 10:
            return f"move {abs(angle_offset):.0f} degrees left to avoid"
        elif angle_offset < -10:
            return f"move {abs(angle_offset):.0f} degrees right to avoid"
        elif angle_offset > 0:
            return "move slightly left to avoid"
        elif angle_offset < 0:
            return "move slightly right to avoid"
        else:
            return "obstacle directly ahead, stop or move around"

    def detect_obstacles(self, image_data, image_width=None):
        """Detect obstacles in the provided image data with distance and direction."""
        try:
            # Convert image data (bytes) to numpy array
            nparr = np.frombuffer(image_data, np.uint8)
            img = cv2.imdecode(nparr, cv2.IMREAD_COLOR)
            if img is None:
                logger.error("Failed to decode image")
                return {"status": "error", "message": "Failed to decode image"}, 400

            img_height, img_width = img.shape[:2]
            if image_width:
                img_width = int(image_width)

            # Perform YOLO detection
            results = self.model(img, conf=0.5)  # Confidence threshold 0.5
            obstacles = []

            for result in results:
                for box in result.boxes:
                    class_id = int(box.cls)
                    class_name = self.model.names[class_id]
                    confidence = float(box.conf)
                    xyxy = box.xyxy[0].cpu().numpy()  # [x_min, y_min, x_max, y_max]
                    
                    # Calculate bounding box properties
                    bbox_width = float(xyxy[2] - xyxy[0])
                    bbox_height = float(xyxy[3] - xyxy[1])
                    bbox_center_x = float((xyxy[0] + xyxy[2]) / 2)
                    bbox_center_y = float((xyxy[1] + xyxy[3]) / 2)
                    
                    # Estimate distance
                    estimated_distance = self.estimate_distance(bbox_height, class_name)
                    
                    # Calculate direction angle
                    angle_offset = self.calculate_direction_angle(bbox_center_x, img_width)
                    
                    # Get avoidance direction
                    avoidance_instruction = self.get_avoidance_direction(angle_offset)
                    
                    # Determine obstacle position description
                    if angle_offset > 20:
                        position = "far right"
                    elif angle_offset > 5:
                        position = "right"
                    elif angle_offset < -20:
                        position = "far left"  
                    elif angle_offset < -5:
                        position = "left"
                    else:
                        position = "center"
                    
                    obstacles.append({
                        "class": class_name,
                        "confidence": confidence,
                        "bbox": {
                            "x_min": float(xyxy[0]),
                            "y_min": float(xyxy[1]),
                            "x_max": float(xyxy[2]),
                            "y_max": float(xyxy[3]),
                            "center_x": bbox_center_x,
                            "center_y": bbox_center_y,
                            "width": bbox_width,
                            "height": bbox_height
                        },
                        "distance_meters": round(estimated_distance, 1),
                        "angle_degrees": angle_offset,
                        "position": position,
                        "avoidance_instruction": avoidance_instruction
                    })

            # Sort obstacles by distance (closest first)
            obstacles.sort(key=lambda x: x['distance_meters'])

            logger.info(f"Detected {len(obstacles)} obstacles with distance and direction info")
            return {"status": "success", "obstacles": obstacles}, 200
        except Exception as e:
            logger.error(f"Error detecting obstacles: {str(e)}")
            return {"status": "error", "message": str(e)}, 500