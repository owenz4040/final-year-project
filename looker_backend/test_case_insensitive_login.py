#!/usr/bin/env python3
"""
Test script to verify case-insensitive login functionality
"""

import requests
import json

# Test configuration
BASE_URL = "http://localhost:5000"
TEST_USER = {
    "name": "TestUser",
    "mobile_number": "1234567890"
}

def test_case_insensitive_login():
    """Test that login works with different case variations of the username"""
    
    print("🧪 Testing Case-Insensitive Login Functionality")
    print("=" * 50)
    
    # First, register a user with mixed case
    print(f"1. Registering user: {TEST_USER['name']}")
    register_response = requests.post(
        f"{BASE_URL}/register",
        json=TEST_USER,
        headers={"Content-Type": "application/json"}
    )
    
    if register_response.status_code == 200:
        print("✅ User registered successfully")
    elif register_response.status_code == 409:
        print("ℹ️  User already exists")
    else:
        print(f"❌ Registration failed: {register_response.text}")
        return
    
    # Test different case variations
    test_cases = [
        ("testuser", "lowercase"),
        ("TESTUSER", "UPPERCASE"), 
        ("TestUser", "MixedCase"),
        ("tEstUsEr", "rAnDoMcAsE")
    ]
    
    print("\n2. Testing login with different case variations:")
    print("-" * 40)
    
    for test_name, description in test_cases:
        test_login_data = {
            "name": test_name,
            "mobile_number": TEST_USER["mobile_number"]
        }
        
        print(f"Testing {description}: '{test_name}'")
        
        login_response = requests.post(
            f"{BASE_URL}/login",
            json=test_login_data,
            headers={"Content-Type": "application/json"}
        )
        
        if login_response.status_code == 200:
            print(f"✅ Login successful with '{test_name}'")
        else:
            print(f"❌ Login failed with '{test_name}': {login_response.text}")
    
    print("\n3. Testing My Places case-insensitive functionality:")
    print("-" * 40)
    
    # Add a place with original case
    place_data = {
        "user_name": TEST_USER["name"],
        "user_mobile": TEST_USER["mobile_number"],
        "destination_name": "Test Location",
        "latitude": 40.7128,
        "longitude": -74.0060
    }
    
    add_place_response = requests.post(
        f"{BASE_URL}/myplaces",
        json=place_data,
        headers={"Content-Type": "application/json"}
    )
    
    if add_place_response.status_code == 201:
        print("✅ Place added successfully")
        
        # Try to retrieve places with different case
        for test_name, description in test_cases:
            params = {
                "user_name": test_name,
                "user_mobile": TEST_USER["mobile_number"]
            }
            
            get_places_response = requests.get(
                f"{BASE_URL}/myplaces",
                params=params
            )
            
            if get_places_response.status_code == 200:
                places = get_places_response.json().get('places', [])
                print(f"✅ Retrieved {len(places)} places with '{test_name}'")
            else:
                print(f"❌ Failed to get places with '{test_name}': {get_places_response.text}")
    else:
        print(f"❌ Failed to add place: {add_place_response.text}")
    
    print("\n🎉 Case-insensitive login test completed!")

if __name__ == "__main__":
    try:
        test_case_insensitive_login()
    except requests.exceptions.ConnectionError:
        print("❌ Could not connect to the server. Make sure the backend is running on http://localhost:5000")
    except Exception as e:
        print(f"❌ Test failed with error: {str(e)}")
