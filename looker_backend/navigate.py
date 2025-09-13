import requests
import logging
import os
import html
from bs4 import BeautifulSoup

# Configure logging
logger = logging.getLogger(__name__)

class Navigation:
    def __init__(self):
        self.api_key = os.getenv('GOOGLE_MAPS_API_KEY')
        logger.info(f"Loaded API key in Navigation: {self.api_key}")
        if not self.api_key:
            logger.error("Google Maps API key not found in environment variables")
            raise ValueError("Google Maps API key not found")
        self.base_url = "https://maps.googleapis.com/maps/api"

    def navigate(self, origin_lat, origin_lng, destination_lat=None, destination_lng=None, destination_place_id=None):
        """Fetch navigation route from origin to destination using Google Maps Directions API."""
        if not origin_lat or not origin_lng:
            logger.error("Missing required parameters: origin_lat or origin_lng")
            return {"status": "error", "message": "Origin coordinates are required"}, 400

        # Check if we have destination coordinates or place_id
        if not destination_lat and not destination_lng and not destination_place_id:
            logger.error("Missing destination: need either coordinates or place_id")
            return {"status": "error", "message": "Destination coordinates or place_id is required"}, 400

        try:
            # Convert parameters to float to handle string inputs
            origin_lat = float(origin_lat)
            origin_lng = float(origin_lng)
            
            # Build destination parameter
            if destination_lat and destination_lng:
                destination = f"{float(destination_lat)},{float(destination_lng)}"
            elif destination_place_id:
                destination = f"place_id:{destination_place_id}"
            else:
                return {"status": "error", "message": "Invalid destination parameters"}, 400

            directions_url = (
                f"{self.base_url}/directions/json"
                f"?origin={origin_lat},{origin_lng}"
                f"&destination={destination}"
                f"&mode=walking"
                f"&key={self.api_key}"
                f"&region=KE"
            )
            logger.debug(f"Directions URL: {directions_url}")
            response = requests.get(directions_url, timeout=5)
            directions_data = response.json()
            logger.debug(f"Directions API response: status={response.status_code}, body={directions_data}")

            if directions_data['status'] == 'OK':
                route = directions_data['routes'][0]
                polyline = route['overview_polyline']['points']
                steps = [
                    {
                        "instruction": BeautifulSoup(step.get('html_instructions', ''), 'html.parser').get_text(),
                        "distance_meters": step['distance']['value'],  # Distance in meters
                        "distance_text": step['distance']['text'],
                        "duration_text": step['duration']['text'],
                        "end_location": {
                            "lat": step['end_location']['lat'],
                            "lng": step['end_location']['lng']
                        }
                    }
                    for step in route['legs'][0]['steps']
                ]
                return {
                    "status": "success",
                    "polyline": polyline,
                    "steps": steps,
                    "start_address": route['legs'][0]['start_address'],
                    "end_address": route['legs'][0]['end_address'],
                    "total_distance": route['legs'][0]['distance']['text'],
                    "total_duration": route['legs'][0]['duration']['text']
                }, 200
            elif directions_data['status'] == 'ZERO_RESULTS':
                return {"status": "success", "polyline": "", "steps": [], "start_address": "", "end_address": "", "total_distance": "", "total_duration": ""}, 200
            else:
                logger.error(f"Directions API error: {directions_data['status']}, message: {directions_data.get('error_message', 'Unknown error')}")
                return {
                    "status": "error",
                    "message": f"Navigation failed: {directions_data.get('error_message', 'Unknown error')}"
                }, 500
        except ValueError as ve:
            logger.error(f"Parameter conversion error: {str(ve)}")
            return {"status": "error", "message": "Invalid parameter format"}, 400
        except Exception as e:
            logger.error(f"Error in navigation: {str(e)}")
            return {"status": "error", "message": f"Navigation failed: {str(e)}"}, 500