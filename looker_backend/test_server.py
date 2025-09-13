"""
Quick test to verify the admin logs endpoint works correctly
"""
import sys
import os
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from flask import Flask
from useradmin import useradmin_bp

app = Flask(__name__)
app.register_blueprint(useradmin_bp)

@app.route('/test')
def test_route():
    return {'status': 'Server is running!'}

if __name__ == '__main__':
    print("🚀 Starting test server for admin endpoint...")
    print("📋 Testing /admin/logs endpoint...")
    
    # Import what we need
    from pymongo import MongoClient
    
    # Quick test before starting server
    try:
        client = MongoClient('mongodb://localhost:27017/')
        db = client['looker_db']
        log_count = db['mobile_logs'].count_documents({})
        print(f"✅ Found {log_count} mobile logs in database")
        
        app.run(host='127.0.0.1', port=5000, debug=False)
        
    except Exception as e:
        print(f"❌ Error: {e}")
