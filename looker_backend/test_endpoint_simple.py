import requests
import urllib.parse

name = 'owen'
mobile = '0703551813'
mobile_encoded = urllib.parse.quote(mobile)
url = f'http://localhost:8080/admin/user/myplaces?name={name}&mobile_number={mobile_encoded}'

print(f'Testing: {url}')

try:
    response = requests.get(url, timeout=10)
    print(f'Status: {response.status_code}')
    
    if response.status_code == 200:
        data = response.json()
        print(f'Places found: {data.get("total", 0)}')
        print(f'Status: {data.get("status", "unknown")}')
        
        if data.get('total', 0) > 0:
            print('\nSample places:')
            for i, place in enumerate(data.get('my_places', [])[:3]):
                print(f'  {i+1}. {place.get("place_name", "No name")} at {place.get("address", "No address")}')
        else:
            print('No places returned!')
    else:
        print(f'Error response: {response.text}')
        
except Exception as e:
    print(f'Error: {e}')
