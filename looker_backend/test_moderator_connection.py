import requests
import json

# Test what the moderator should see
backend_ip = '192.168.0.103'
backend_port = '8080' 
url = f'http://{backend_ip}:{backend_port}/admin/logs'

print(f'Testing URL: {url}')
try:
    r = requests.get(url)
    print(f'Status: {r.status_code}')
    if r.status_code == 200:
        data = r.json()
        print(f'Response keys: {list(data.keys())}')
        print(f'Total logs: {data["total_count"]}')
        print(f'Status: {data["status"]}')
        if data['logs']:
            print(f'First log sample: {data["logs"][0]["message"]}')
            print(f'First log action: {data["logs"][0]["action"]}')
            
            # Check what would be filtered out
            filtered_count = 0
            for log in data['logs']:
                message = log.get('message', '').lower()
                action = log.get('action', '').lower()
                
                # Apply the new filter logic
                if not (message.__contains__('image processing') or 
                       message.__contains__('image data') or
                       action == 'obstacle_detection_response'):
                    filtered_count += 1
            
            print(f'Logs that would pass filter: {filtered_count}')
    else:
        print(f'Error response: {r.text}')
except Exception as e:
    print(f'Connection error: {e}')
