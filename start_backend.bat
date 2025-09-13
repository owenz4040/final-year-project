@echo off
echo Starting Looker Backend Server...
echo ================================
cd /d "c:\Users\Colin\Desktop\looker_project\looker_backend"
echo Current directory: %cd%
echo.
echo Server will start on: http://10.89.243.6:8080
echo Press Ctrl+C to stop the server
echo.
python app.py
pause
