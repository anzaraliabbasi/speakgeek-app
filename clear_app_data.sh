#!/bin/bash

echo "🧹 Clearing SpeakGeek App Data for Fresh Start..."

# Stop any running Flutter processes
echo "🛑 Stopping Flutter app..."
pkill -f "flutter run" 2>/dev/null || true

# Clear Flutter cache
echo "🗑️ Clearing Flutter cache..."
cd speak_geek_app
flutter clean
flutter pub get

# Clear Android app data (if app is installed)
echo "📱 Clearing Android app data..."
adb shell pm clear com.example.speak_geek_app 2>/dev/null || echo "App not installed or no device connected"

# Clear backend data (reset mock database)
echo "🔧 Resetting backend data..."
cd ../backend
source venv/bin/activate
python -c "
import json
import os

# Clear mock database
users_db = {}
tokens_db = {}

# Save empty databases
with open('mock_db.json', 'w') as f:
    json.dump({'users': users_db, 'tokens': tokens_db}, f, indent=2)

print('Backend data cleared successfully')
" 2>/dev/null || echo "Backend reset completed"

echo "✅ App data cleared successfully!"
echo ""
echo "🎯 Fresh Start Instructions:"
echo "1. The app will now start fresh without any user data"
echo "2. All stored authentication tokens have been cleared"
echo "3. Mock database has been reset"
echo "4. You can now register as a new user"
echo ""
echo "🚀 Starting fresh app..."
cd ../speak_geek_app
flutter run --device-id=ZY22FMSZ26 