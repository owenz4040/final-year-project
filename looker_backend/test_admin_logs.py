import requests
import json

try:
    # Test the admin logs endpoint
    response = requests.get('http://localhost:5000/admin/logs')
    print(f"Status Code: {response.status_code}")
    
    if response.status_code == 200:
        data = response.json()
        print(f"Response Status: {data.get('status')}")
        print(f"Number of logs: {len(data.get('logs', []))}")
        
        if data.get('logs'):
            print("\nFirst log entry:")
            first_log = data['logs'][0]
            for key, value in first_log.items():
                print(f"  {key}: {value}")
    else:
        print(f"Error: {response.text}")
        
except requests.exceptions.ConnectionError:
    print("ERROR: Cannot connect to backend server. Make sure it's running on localhost:5000")
except Exception as e:
    print(f"ERROR: {e}")
