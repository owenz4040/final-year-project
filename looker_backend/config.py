
import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    MONGO_URI = os.getenv('MONGO_URI')
    GOOGLE_MAPS_API_KEY = os.getenv('GOOGLE_MAPS_API_KEY')
    GOOGLE_MAPS_SIGNING_SECRET = os.getenv('GOOGLE_MAPS_SIGNING_SECRET')
    SECRET_KEY = os.getenv('FLASK_SECRET_KEY')
    BACKEND_IP = os.getenv('BACKEND_IP')
    BACKEND_PORT = os.getenv('BACKEND_PORT')
