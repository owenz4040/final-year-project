"""
Test the actual Flask endpoint for my_places
"""

import requests
import urllib.parse
import json

def test_flask_endpoint():
    print("🌐 TESTING FLASK MY_PLACES ENDPOINT")
    print("=" * 50)
    
    base_url = "http://localhost:5000"  # Default Flask port
    
    # Test parameters
    name = "owen"
    mobile_number = "0703551813"
    mobile_encoded = urllib.parse.quote(mobile_number)
    
    # Test the endpoint
    url = f"{base_url}/admin/user/myplaces?name={name}&mobile_number={mobile_encoded}"
    
    print(f"Testing URL: {url}")
    print(f"User: {name} ({mobile_number})")
    
    try:
        response = requests.get(url, timeout=10)
        
        print(f"\n📡 Response Status: {response.status_code}")
        
        if response.status_code == 200:
            data = response.json()
            status = data.get('status', 'unknown')
            places = data.get('my_places', [])
            total = data.get('total', 0)
            
            print(f"✅ Status: {status}")
            print(f"📊 Total Places: {total}")
            
            if total > 0:
                print(f"\n📋 Places Found:")
                for i, place in enumerate(places[:5]):  # Show first 5
                    place_name = place.get('place_name', 'No name')
                    address = place.get('address', 'No address')
                    source = place.get('source', 'collection')
                    print(f"   {i+1}. {place_name}")
                    print(f"      📍 Address: {address}")
                    print(f"      🔍 Source: {source}")
                    print()
                
                print(f"🎊 SUCCESS! Moderator should show these places.")
                return True
            else:
                print(f"⚠️ No places returned by endpoint")
                return False
                
        else:
            print(f"❌ HTTP Error: {response.status_code}")
            try:
                error_data = response.json()
                print(f"Error details: {error_data}")
            except:
                print(f"Error text: {response.text}")
            return False
            
    except requests.exceptions.ConnectionError:
        print(f"🔌 Connection Error: Backend server not running")
        print(f"💡 Start backend with: python app.py")
        return False
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def test_backend_status():
    """Check if backend is running"""
    print("🔍 CHECKING BACKEND STATUS")
    print("-" * 30)
    
    try:
        response = requests.get("http://localhost:5000/admin/users", timeout=5)
        if response.status_code == 200:
            print("✅ Backend is running on port 5000")
            return True
        else:
            print(f"⚠️ Backend responding but with status: {response.status_code}")
            return False
    except:
        print("❌ Backend not running on port 5000")
        
    # Try port 8080 (as shown in the logs)
    try:
        response = requests.get("http://localhost:8080/admin/users", timeout=5)
        if response.status_code == 200:
            print("✅ Backend is running on port 8080")
            return True
        else:
            print(f"⚠️ Backend responding on 8080 but with status: {response.status_code}")
            return False
    except:
        print("❌ Backend not running on port 8080")
        return False

if __name__ == "__main__":
    # Check backend status first
    backend_running = test_backend_status()
    
    if backend_running:
        print()
        success = test_flask_endpoint()
        
        if success:
            print(f"\n🎯 CONCLUSION:")
            print(f"✅ Backend endpoint is working correctly")
            print(f"✅ Data exists and is being returned")
            print(f"✅ Moderator should show the saved places")
            print(f"\n💡 If moderator still shows 'no saved places':")
            print(f"   1. Clear browser cache")
            print(f"   2. Hard refresh (Ctrl+F5)")
            print(f"   3. Check browser developer console for errors")
        else:
            print(f"\n⚠️ Endpoint has issues - check backend logs")
    else:
        print(f"\n💡 Start the backend server first:")
        print(f"   cd looker_backend")
        print(f"   python app.py")
