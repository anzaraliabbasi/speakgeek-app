#!/bin/bash

# SpeakGeek App Launcher
# This script starts both the backend and Flutter app

echo "🚀 Starting SpeakGeek App..."

# Function to cleanup processes on exit
cleanup() {
    echo "🛑 Stopping services..."
    if [ ! -z "$BACKEND_PID" ]; then
        kill $BACKEND_PID 2>/dev/null
    fi
    if [ ! -z "$FLUTTER_PID" ]; then
        kill $FLUTTER_PID 2>/dev/null
    fi
    echo "✅ Services stopped"
    exit 0
}

# Set up signal handlers
trap cleanup SIGINT SIGTERM

# Start backend
echo "🔧 Starting Python backend..."
cd backend
source venv/bin/activate
python main.py &
BACKEND_PID=$!
cd ..

# Wait a moment for backend to start
sleep 3

# Start Flutter app
echo "📱 Starting Flutter app..."
cd speak_geek_app
flutter run --device-id=ZY22FMSZ26 &
FLUTTER_PID=$!
cd ..

echo "✅ Both services started!"
echo "📊 Backend running on http://localhost:8000"
echo "📱 Flutter app running on Android device"
echo ""
echo "Press Ctrl+C to stop all services"

# Wait for any process to finish
wait 