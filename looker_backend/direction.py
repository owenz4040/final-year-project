import logging

logger = logging.getLogger(__name__)

class DistanceEstimator:
    def __init__(self, focal_length=800, camera_fov=60):
        """Initialize distance estimator with camera parameters."""
        self.focal_length = focal_length  # In pixels, approximate for typical phone camera
        self.camera_fov = camera_fov  # Field of view in degrees
        logger.info(f"DistanceEstimator initialized with focal_length={focal_length}, fov={camera_fov}")

    def estimate_distance(self, bbox, image_width, known_width=0.5):
        """Estimate distance in meters based on bounding box size."""
        try:
            # Calculate bounding box width in pixels
            bbox_width = bbox['x_max'] - bbox['x_min']
            if bbox_width <= 0:
                logger.error("Invalid bounding box width")
                return None

            # Estimate distance: distance = (known_width * focal_length) / bbox_width
            # known_width: assumed object width in meters (e.g., 0.5m for a person)
            distance = (known_width * self.focal_length) / bbox_width
            distance = round(distance, 2)  # Round to 2 decimal places

            # Estimate angle to object center (for turn instructions)
            bbox_center_x = (bbox['x_min'] + bbox['x_max']) / 2
            angle = ((bbox_center_x / image_width) - 0.5) * self.camera_fov
            angle = round(angle, 1)  # Round to 1 decimal place

            logger.info(f"Estimated distance: {distance}m, angle: {angle}°")
            return {"distance_meters": distance, "angle_degrees": angle}
        except Exception as e:
            logger.error(f"Error estimating distance: {str(e)}")
            return None