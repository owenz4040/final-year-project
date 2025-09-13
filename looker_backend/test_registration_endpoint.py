#!/usr/bin/env python3
"""
Test script to verify registration endpoint is working
"""

import requests
import json

# Test configuration
BASE_URL = "http://192.168.0.102:8080"  # Using the IP from .env file

def test_registration_endpoint():
    """Test that the registration endpoint is working"""
    
    print("🧪 Testing Registration Endpoint")
    print("=" * 40)
    
    # Test data
    test_user = {
        "name": "TestRegistration",
        "mobile_number": "9999999999"
    }
    
    print(f"Testing registration at: {BASE_URL}/register")
    print(f"User data: {test_user}")
    
    try:
        # Test registration endpoint
        response = requests.post(
            f"{BASE_URL}/register",
            json=test_user,
            headers={"Content-Type": "application/json"},
            timeout=10
        )
        
        print(f"\nResponse Status Code: {response.status_code}")
        print(f"Response Headers: {dict(response.headers)}")
        print(f"Response Body: {response.text}")
        
        if response.status_code == 200:
            print("✅ Registration endpoint is working!")
        elif response.status_code == 409:
            print("ℹ️  User already exists (this is normal)")
        else:
            print(f"❌ Registration failed with status: {response.status_code}")
        
        # Try to get response JSON
        try:
            response_json = response.json()
            print(f"Response JSON: {json.dumps(response_json, indent=2)}")
        except:
            print("Could not parse response as JSON")
            
    except requests.exceptions.ConnectionError:
        print(f"❌ Could not connect to {BASE_URL}")
        print("Make sure the backend server is running")
    except requests.exceptions.Timeout:
        print("❌ Request timed out")
    except Exception as e:
        print(f"❌ Unexpected error: {str(e)}")

def test_server_health():
    """Test if the server is running"""
    print("\n🔍 Testing Server Health")
    print("=" * 30)
    
    try:
        # Try a simple GET request to see if server responds
        response = requests.get(f"{BASE_URL}/", timeout=5)
        print(f"Server responded with status: {response.status_code}")
    except requests.exceptions.ConnectionError:
        print("❌ Server is not responding")
        return False
    except Exception as e:
        print(f"Server health check error: {e}")
        return False
    
    return True

if __name__ == "__main__":
    # First check if server is running
    if test_server_health():
        test_registration_endpoint()
    else:
        print("\n💡 To start the backend server:")
        print("   cd looker_backend")
        print("   python app.py")
