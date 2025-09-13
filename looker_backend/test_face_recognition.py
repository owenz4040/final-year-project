#!/usr/bin/env python3
"""
Test script for face recognition functionality
"""

import requests
import json
import base64
import os

# Backend URL
BASE_URL = "http://localhost:8080"

def test_face_registration():
    """Test face registration functionality"""
    print("Testing face registration...")
    
    # Test data
    test_data = {
        "name": "Test User",
        "mobile_number": "1234567890",
        "face_image": "data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAv/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCdABmX/9k="  # Minimal base64 image
    }
    
    try:
        response = requests.post(f"{BASE_URL}/register", json=test_data)
        print(f"Registration response: {response.status_code}")
        print(f"Response body: {response.json()}")
        return response.status_code == 200
    except Exception as e:
        print(f"Registration test failed: {e}")
        return False

def test_face_login():
    """Test face login functionality"""
    print("\nTesting face login...")
    
    # Test data
    test_data = {
        "face_image": "data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAv/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCdABmX/9k="  # Minimal base64 image
    }
    
    try:
        response = requests.post(f"{BASE_URL}/login", json=test_data)
        print(f"Face login response: {response.status_code}")
        print(f"Response body: {response.json()}")
        return response.status_code == 200
    except Exception as e:
        print(f"Face login test failed: {e}")
        return False

def test_traditional_login():
    """Test traditional login functionality"""
    print("\nTesting traditional login...")
    
    # Test data
    test_data = {
        "name": "Test User",
        "mobile_number": "1234567890"
    }
    
    try:
        response = requests.post(f"{BASE_URL}/login", json=test_data)
        print(f"Traditional login response: {response.status_code}")
        print(f"Response body: {response.json()}")
        return response.status_code == 200
    except Exception as e:
        print(f"Traditional login test failed: {e}")
        return False

def test_face_verification():
    """Test face verification endpoint"""
    print("\nTesting face verification...")
    
    # Test data
    test_data = {
        "face_image": "data:image/jpeg;base64,/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBQYFBAYGBQYHBwYIChAKCgkJChQODwwQFxQYGBcUFhYaHSUfGhsjHBYWICwgIyYnKSopGR8tMC0oMCUoKSj/2wBDAQcHBwoIChMKChMoGhYaKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCgoKCj/wAARCAABAAEDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAv/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAAAAX/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCdABmX/9k="  # Minimal base64 image
    }
    
    try:
        response = requests.post(f"{BASE_URL}/verify_face", json=test_data)
        print(f"Face verification response: {response.status_code}")
        print(f"Response body: {response.json()}")
        return response.status_code == 200
    except Exception as e:
        print(f"Face verification test failed: {e}")
        return False

def main():
    """Run all tests"""
    print("Starting face recognition tests...")
    
    # Test registration
    registration_success = test_face_registration()
    
    # Test face login
    face_login_success = test_face_login()
    
    # Test traditional login
    traditional_login_success = test_traditional_login()
    
    # Test face verification
    verification_success = test_face_verification()
    
    print("\n" + "="*50)
    print("TEST RESULTS:")
    print(f"Registration: {'PASS' if registration_success else 'FAIL'}")
    print(f"Face Login: {'PASS' if face_login_success else 'FAIL'}")
    print(f"Traditional Login: {'PASS' if traditional_login_success else 'FAIL'}")
    print(f"Face Verification: {'PASS' if verification_success else 'FAIL'}")
    print("="*50)

if __name__ == "__main__":
    main() 