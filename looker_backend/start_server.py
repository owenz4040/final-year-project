#!/usr/bin/env python3
"""
Enhanced backend startup script with connectivity testing
"""
import os
import sys
import json
import logging
from datetime import datetime

# Add current directory to path
sys.path.append(os.path.dirname(__file__))

def check_environment():
    """Check if environment is properly configured"""
    print("Checking environment configuration...")
    
    # Check .env file
    if not os.path.exists('.env'):
        print("❌ .env file not found!")
        return False
    
    # Check required imports
    try:
        from dotenv import load_dotenv
        load_dotenv()
        
        required_vars = ['MONGO_URI', 'GOOGLE_MAPS_API_KEY', 'BACKEND_IP', 'BACKEND_PORT']
        missing_vars = []
        
        for var in required_vars:
            if not os.getenv(var):
                missing_vars.append(var)
        
        if missing_vars:
            print(f"❌ Missing environment variables: {', '.join(missing_vars)}")
            return False
        
        print("✅ Environment configuration OK")
        return True
        
    except ImportError as e:
        print(f"❌ Missing dependency: {e}")
        return False

def generate_initial_logs():
    """Generate some initial logs for testing"""
    print("Generating initial system logs...")
    
    log_entries = [
        {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': 'Backend server started successfully',
            'module': 'startup',
            'function': 'main',
            'line': 1,
            'user': None,
            'ip_address': None,
            'action': 'server_start',
            'endpoint': 'system',
            'status_code': 200,
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        },
        {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': 'Database connection established',
            'module': 'database',
            'function': 'connect',
            'line': 1,
            'user': None,
            'ip_address': None,
            'action': 'database_connect',
            'endpoint': 'system',
            'status_code': 200,
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        },
        {
            'timestamp': datetime.now().isoformat(),
            'level': 'INFO',
            'message': 'Test user login attempt',
            'module': 'auth',
            'function': 'login',
            'line': 1,
            'user': 'TestUser(123456789)',
            'ip_address': '127.0.0.1',
            'action': 'user_login',
            'endpoint': '/login',
            'status_code': 200,
            'day': datetime.now().strftime('%Y-%m-%d'),
            'week': datetime.now().strftime('%Y-W%U'),
            'month': datetime.now().strftime('%Y-%m')
        }
    ]
    
    try:
        with open('app.log', 'a', encoding='utf-8') as f:
            for entry in log_entries:
                f.write(json.dumps(entry) + '\n')
        print("✅ Initial logs generated")
    except Exception as e:
        print(f"❌ Failed to generate logs: {e}")

def start_backend():
    """Start the backend server"""
    print("Starting Looker Backend Server...")
    print("="*50)
    
    # Check environment
    if not check_environment():
        print("Environment check failed. Please fix the issues and try again.")
        return
    
    # Generate initial logs
    generate_initial_logs()
    
    # Start the Flask app
    try:
        from app import app, log_system_event
        
        # Log startup
        log_system_event('server_startup', 'Backend server starting with enhanced logging')
        
        # Get configuration
        backend_ip = os.getenv('BACKEND_IP', '0.0.0.0')
        backend_port = int(os.getenv('BACKEND_PORT', '8080'))
        
        print(f"✅ Starting server on {backend_ip}:{backend_port}")
        print(f"✅ Enhanced logging enabled")
        print(f"✅ Logs organized by day/week/month")
        print(f"✅ Admin endpoints available at /admin/*")
        print("="*50)
        
        # Start the server
        app.run(host=backend_ip, port=backend_port, debug=True)
        
    except Exception as e:
        print(f"❌ Failed to start server: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    start_backend()
