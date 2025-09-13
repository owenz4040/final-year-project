@echo off
echo Checking MongoDB Installation...
echo ================================

REM Check if MongoDB is installed
where mongod >nul 2>nul
if %ERRORLEVEL% EQU 0 (
    echo ✅ MongoDB is installed
    goto start_mongodb
) else (
    echo ❌ MongoDB is not installed
    goto install_mongodb
)

:install_mongodb
echo.
echo 🔧 Installing MongoDB...
echo This will install MongoDB Community Edition using Chocolatey
echo.
pause

REM Check if Chocolatey is installed
where choco >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo Installing Chocolatey first...
    powershell -Command "Set-ExecutionPolicy Bypass -Scope Process -Force; [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072; iex ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))"
)

echo Installing MongoDB...
choco install mongodb -y

if %ERRORLEVEL% EQU 0 (
    echo ✅ MongoDB installed successfully
) else (
    echo ❌ Failed to install MongoDB
    echo Please install MongoDB manually from: https://www.mongodb.com/try/download/community
    pause
    exit /b 1
)

:start_mongodb
echo.
echo 🚀 Starting MongoDB...

REM Create data directory if it doesn't exist
if not exist "C:\data\db\" mkdir "C:\data\db"

REM Start MongoDB service
net start MongoDB 2>nul
if %ERRORLEVEL% EQU 0 (
    echo ✅ MongoDB service started
) else (
    echo Starting MongoDB manually...
    start "MongoDB" mongod --dbpath "C:\data\db"
    timeout /t 3 /nobreak >nul
)

echo.
echo 🧪 Testing MongoDB connection...
echo db.runCommand({ping: 1}) | mongo --quiet
if %ERRORLEVEL% EQU 0 (
    echo ✅ MongoDB is running successfully
) else (
    echo ⚠️  MongoDB might still be starting up...
)

echo.
echo ✅ MongoDB setup complete!
echo You can now start the backend server.
echo.
pause
