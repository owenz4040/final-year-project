#!/usr/bin/env python3
"""
Test script to verify backend connectivity and generate sample logs
"""
import requests
import json

# Test backend connectivity
BACKEND_URL = "http://192.168.0.103:8080"

def test_backend_connection():
    """Test if backend is accessible"""
    try:
        # Try to get logs
        response = requests.get(f"{BACKEND_URL}/admin/logs", timeout=10)
        print(f"Logs endpoint response: {response.status_code}")
        if response.status_code == 200:
            data = response.json()
            print(f"Logs returned: {len(data.get('logs', []))} entries")
            print(f"Response structure: {list(data.keys())}")
            return True
        else:
            print(f"Error response: {response.text}")
            return False
    except Exception as e:
        print(f"Connection failed: {e}")
        return False

def generate_test_logs():
    """Generate some test logs"""
    try:
        response = requests.post(f"{BACKEND_URL}/admin/logs/test", timeout=10)
        print(f"Test logs response: {response.status_code}")
        if response.status_code == 200:
            data = response.json()
            print(f"Test logs result: {data}")
            return True
        else:
            print(f"Error generating test logs: {response.text}")
            return False
    except Exception as e:
        print(f"Failed to generate test logs: {e}")
        return False

def test_localhost_fallback():
    """Test localhost as fallback"""
    try:
        response = requests.get("http://localhost:8080/admin/logs", timeout=5)
        print(f"Localhost response: {response.status_code}")
        if response.status_code == 200:
            data = response.json()
            print(f"Localhost logs: {len(data.get('logs', []))} entries")
            return True
        else:
            print(f"Localhost error: {response.text}")
            return False
    except Exception as e:
        print(f"Localhost connection failed: {e}")
        return False

if __name__ == "__main__":
    print("Testing backend connectivity...")
    print("="*50)
    
    print("\n1. Testing configured backend (192.168.0.103:8080)...")
    backend_works = test_backend_connection()
    
    print("\n2. Testing localhost fallback...")
    localhost_works = test_localhost_fallback()
    
    if backend_works:
        print("\n3. Generating test logs...")
        generate_test_logs()
        
        print("\n4. Re-checking logs after test generation...")
        test_backend_connection()
    
    print("\n" + "="*50)
    print("SUMMARY:")
    print(f"Backend (192.168.0.103:8080): {'✓ Working' if backend_works else '✗ Failed'}")
    print(f"Localhost fallback: {'✓ Working' if localhost_works else '✗ Failed'}")
    
    if not backend_works and not localhost_works:
        print("\nRecommendations:")
        print("1. Check if the backend server is running")
        print("2. Verify the IP address in .env files")
        print("3. Check firewall settings")
        print("4. Try running the backend on localhost for testing")
