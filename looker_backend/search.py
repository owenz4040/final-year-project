
import requests
import logging
import os
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Configure logging
logger = logging.getLogger(__name__)

class PlaceSearch:
    def __init__(self):
        self.api_key = os.getenv('GOOGLE_MAPS_API_KEY')
        if not self.api_key:
            logger.error("Google Maps API key not found in .env")
            raise ValueError("Google Maps API key not found")
        self.base_url = "https://maps.googleapis.com/maps/api"

    def search(self, query):
        """Search for a place in Kenya using Google Maps Geocoding API."""
        if not query or query.strip() == "":
            logger.error("Missing or empty query parameter")
            return {"status": "error", "message": "Query parameter is required"}, 400

        try:
            search_url = (
                f"{self.base_url}/geocode/json"
                f"?address={requests.utils.quote(query)}"
                f"&key={self.api_key}"
                f"&components=country:KE"
            )
            logger.debug(f"Search URL: {search_url}")
            response = requests.get(search_url, timeout=5)
            search_data = response.json()
            logger.debug(f"Search API response: status={response.status_code}, body={search_data}")

            if search_data['status'] == 'OK':
                result = search_data['results'][0]  # Take the most relevant result
                return {
                    "status": "success",
                    "place_id": result.get('place_id', ''),
                    "latitude": result['geometry']['location']['lat'],
                    "longitude": result['geometry']['location']['lng'],
                    "address": result['formatted_address']
                }, 200
            elif search_data['status'] == 'ZERO_RESULTS':
                return {"status": "success", "place_id": "", "latitude": 0.0, "longitude": 0.0, "address": ""}, 200
            else:
                logger.error(f"Search API error: {search_data['status']}")
                return {
                    "status": "error",
                    "message": f"Search failed: {search_data.get('error_message', 'Unknown error')}"
                }, 500
        except Exception as e:
            logger.error(f"Error in search: {str(e)}")
            return {"status": "error", "message": str(e)}, 500

    def place_details(self, place_id):
        """Fetch place details from Google Maps Places API."""
        if not place_id:
            logger.error("Missing place_id parameter")
            return {"status": "error", "message": "Place ID is required"}, 400

        try:
            details_url = (
                f"{self.base_url}/place/details/json"
                f"?place_id={place_id}"
                f"&fields=geometry,formatted_address"
                f"&key={self.api_key}"
            )
            logger.debug(f"Place Details URL: {details_url}")
            response = requests.get(details_url, timeout=5)
            details_data = response.json()
            logger.debug(f"Place Details API response: status={response.status_code}, body={details_data}")

            if details_data['status'] == 'OK':
                result = details_data['result']
                return {
                    "status": "success",
                    "latitude": result['geometry']['location']['lat'],
                    "longitude": result['geometry']['location']['lng'],
                    "address": result['formatted_address']
                }, 200
            else:
                logger.error(f"Place Details API error: {details_data['status']}")
                return {
                    "status": "error",
                    "message": f"Place details failed: {details_data.get('error_message', 'Unknown error')}"
                }, 500
        except Exception as e:
            logger.error(f"Error in place details: {str(e)}")
            return {"status": "error", "message": str(e)}, 500
