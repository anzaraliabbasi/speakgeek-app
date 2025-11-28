#!/bin/bash

# Script to help update backend IP address in Flutter app config
# Run this script after switching WiFi networks

echo "🔍 Finding your current IP address..."

# Try different methods to get IP address
IP=$(hostname -I 2>/dev/null | awk '{print $1}')

if [ -z "$IP" ]; then
    IP=$(ip addr show 2>/dev/null | grep -oP 'inet \K[\d.]+' | grep -v '127.0.0.1' | head -1)
fi

if [ -z "$IP" ]; then
    echo "❌ Could not automatically detect IP address."
    echo "Please run: ip addr show"
    echo "Look for your WiFi adapter and find the 'inet' address"
    exit 1
fi

echo "✅ Found IP address: $IP"
echo ""
echo "📝 Updating app_config.dart..."

CONFIG_FILE="speak_geek_app/lib/config/app_config.dart"

if [ ! -f "$CONFIG_FILE" ]; then
    echo "❌ Config file not found at: $CONFIG_FILE"
    exit 1
fi

# Update the IP address in the config file
sed -i "s/static const String backendIp = '.*';/static const String backendIp = '$IP';/" "$CONFIG_FILE"

echo "✅ Updated backend IP to: $IP"
echo ""
echo "📱 Next steps:"
echo "   1. Restart your Flutter app (hot reload won't pick up config changes)"
echo "   2. Make sure your backend is running on port 8000"
echo "   3. Try logging in again"
echo ""
echo "🔧 To verify backend is running:"
echo "   curl http://$IP:8000/docs"

