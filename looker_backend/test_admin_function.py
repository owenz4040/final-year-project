"""
Direct test of the admin_get_logs function
"""
import sys
import os

# Add the current directory to path
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

# Mock Flask request object
class MockRequest:
    def __init__(self):
        self.args = {}
    
    def get(self, key, default=None):
        return self.args.get(key, default)

# Mock Flask
import types
flask_module = types.ModuleType('flask')
flask_module.request = MockRequest()
flask_module.request.args = MockRequest()
flask_module.jsonify = lambda x: {'mock_response': x}

sys.modules['flask'] = flask_module

try:
    # Import and test the function
    from useradmin import admin_get_logs
    
    print("🧪 TESTING admin_get_logs() function directly...")
    print("=" * 50)
    
    # Call the function
    result = admin_get_logs()
    
    print("✅ Function executed successfully!")
    print(f"📊 Result type: {type(result)}")
    print(f"📋 Result: {result}")
    
    if isinstance(result, dict) and 'mock_response' in result:
        response_data = result['mock_response']
        if response_data.get('status') == 'success':
            logs = response_data.get('logs', [])
            print(f"🎉 SUCCESS: Found {len(logs)} mobile logs")
            
            if logs:
                print(f"📝 First log preview:")
                first_log = logs[0]
                print(f"   - Message: {first_log.get('message', 'N/A')}")
                print(f"   - User: {first_log.get('user_name', 'N/A')}")
                print(f"   - Timestamp: {first_log.get('timestamp', 'N/A')}")
        else:
            print(f"❌ Error in response: {response_data}")
    
    print("\n✅ ADMIN ENDPOINT TEST COMPLETED!")
    
except Exception as e:
    print(f"❌ Error testing admin function: {e}")
    import traceback
    traceback.print_exc()
