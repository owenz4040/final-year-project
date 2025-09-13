import requests
import json
import sys

try:
    # Test the admin logs endpoint
    print("Testing admin/logs endpoint...")
    response = requests.get('http://localhost:5000/admin/logs', timeout=5)
    
    print(f"Status Code: {response.status_code}")
    
    if response.status_code == 200:
        data = response.json()
        print(f"Response Status: {data.get('status')}")
        print(f"Number of logs returned: {len(data.get('logs', []))}")
        
        if data.get('logs'):
            print("\n--- First log entry ---")
            first_log = data['logs'][0]
            for key, value in first_log.items():
                print(f"  {key}: {value}")
                
            print("\n✅ SUCCESS: Mobile logs are being fetched from your looker_db database!")
        else:
            print("❌ No logs found in response")
    else:
        print(f"❌ Error Response: {response.text}")
        
except requests.exceptions.ConnectionError:
    print("❌ ERROR: Cannot connect to backend server.")
    print("Please make sure the Flask server is running on localhost:5000")
    print("To start it, run: python app.py")
except Exception as e:
    print(f"❌ ERROR: {e}")
