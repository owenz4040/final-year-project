# Debug Configuration for Moderator Panel

## Problem Diagnosis

The moderator panel is not showing logs because it cannot connect to the backend server. Here are the steps to diagnose and fix the issue:

### 1. Check Backend Server Status

**Option A: If backend is running on the configured IP (192.168.0.103:8080)**
```bash
# Test from command line
curl http://192.168.0.103:8080/admin/logs

# Or from Python
python test_connectivity.py
```

**Option B: If backend should run on localhost for development**
Update the .env files to use localhost:

**Backend .env:**
```properties
BACKEND_IP=127.0.0.1
BACKEND_PORT=8080
```

**Moderator .env:**
```properties
BACKEND_IP=127.0.0.1
BACKEND_PORT=8080
```

### 2. Quick Fix for Testing

**Temporary: Use localhost for both backend and moderator**

1. **Start backend on localhost:**
   ```bash
   cd looker_backend
   python app.py
   # This will start on 0.0.0.0:8080 (accessible via localhost:8080)
   ```

2. **Update moderator to use localhost temporarily:**
   
   Edit `moderator/lib/app_config.dart`:
   ```dart
   static String get backendBaseUrl {
     // Temporary localhost override for testing
     return 'http://localhost:8080';
     
     // Original dynamic configuration:
     // final ip = dotenv.env['BACKEND_IP'] ?? 'localhost';
     // final port = dotenv.env['BACKEND_PORT'] ?? '8080';
     // return 'http://$ip:$port';
   }
   ```

### 3. Verify Logs Are Being Generated

1. **Start the backend server:**
   ```bash
   cd looker_backend
   python start_server.py
   ```

2. **Generate test logs:**
   ```bash
   curl -X POST http://localhost:8080/admin/logs/test
   ```

3. **Check if logs exist:**
   ```bash
   tail -n 20 app.log
   ```

4. **Test the logs endpoint:**
   ```bash
   curl http://localhost:8080/admin/logs
   ```

### 4. Run Moderator Panel

1. **Update dependencies (if needed):**
   ```bash
   cd moderator
   flutter pub get
   ```

2. **Run the moderator panel:**
   ```bash
   flutter run -d chrome
   ```

3. **Check the System Logs section**

### 5. Network Configuration Issues

If you're running on different machines:

1. **Ensure backend is accessible:**
   - Check Windows Firewall settings
   - Verify the IP address in .env files
   - Test with `telnet 192.168.0.103 8080`

2. **Update all .env files consistently:**
   - `looker/.env`
   - `looker_backend/.env`  
   - `moderator/.env`

### 6. Debug Steps

1. **Check backend logs:**
   ```bash
   cd looker_backend
   python -c "
   import requests
   try:
       r = requests.get('http://localhost:8080/admin/logs')
       print(f'Status: {r.status_code}')
       print(f'Response: {r.json()}')
   except Exception as e:
       print(f'Error: {e}')
   "
   ```

2. **Check moderator console:**
   - Open browser developer tools
   - Look for network errors in console
   - Check if requests are being made to correct URL

### 7. Recommended Fix Sequence

1. **Use localhost for testing:**
   ```bash
   # Terminal 1: Start backend
   cd looker_backend
   python app.py
   
   # Terminal 2: Test connectivity
   curl http://localhost:8080/admin/logs
   
   # Terminal 3: Generate test logs
   curl -X POST http://localhost:8080/admin/logs/test
   
   # Terminal 4: Run moderator
   cd moderator
   flutter run -d chrome
   ```

2. **Update app_config.dart for localhost:**
   ```dart
   static String get backendBaseUrl {
     return 'http://localhost:8080';  // Hardcode for testing
   }
   ```

3. **Verify logs appear in moderator panel**

4. **Once working, configure proper network addresses**

### 8. Expected Results

After fixing, you should see:
- Backend logs in `looker_backend/app.log`
- Logs displayed in moderator panel's "System Logs" section
- Ability to filter logs by date, user, action type
- Real-time updates when refreshing

### 9. Common Issues

- **CORS errors:** Backend has CORS enabled, should not be an issue
- **Port conflicts:** Change port if 8080 is in use
- **Firewall:** Windows Firewall may block external connections
- **Network:** Ensure devices are on same network for IP-based connections
