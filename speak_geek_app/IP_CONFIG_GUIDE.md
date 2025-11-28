# 🔧 IP Address Configuration Guide

## When Switching WiFi Networks

When you switch WiFi networks, your computer gets a new IP address. You need to update the IP address in your Flutter app so it can connect to your backend server.

## 📝 Quick Steps

1. **Find your computer's new IP address:**
   - Linux: Run `ip addr show` or `hostname -I`
   - Windows: Run `ipconfig` in Command Prompt
   - Mac: Run `ifconfig` in Terminal
   - Look for your WiFi adapter's IP address (usually starts with `192.168.` or `10.`)

2. **Update the IP in the config file:**
   - Open: `lib/config/app_config.dart`
   - Find line: `static const String backendIp = '192.168.100.11';`
   - Replace with your new IP: `static const String backendIp = '192.168.X.X';`
   - **Don't include** `http://` or port number, just the IP

3. **Hot restart the app:**
   - Press `r` in the terminal where Flutter is running, or
   - Stop and restart the app

## 📍 File Location

**File to edit:** `lib/config/app_config.dart`

**Line to change:** 
```dart
static const String backendIp = '192.168.100.11'; // ⬅️ UPDATE THIS IP
```

## ✅ Example

If your computer's new IP is `192.168.1.50`, change:
```dart
static const String backendIp = '192.168.100.11';
```
to:
```dart
static const String backendIp = '192.168.1.50';
```

## 🔍 How It Works

- The `app_config.dart` file stores your backend IP
- The `api_service.dart` uses this config for all API calls
- All screens automatically use the updated IP
- Audio playback URLs also use this IP address

## 📱 For Different Scenarios

- **Physical device:** Use your computer's local IP (e.g., `192.168.1.50`)
- **Android emulator:** Use `10.0.2.2` (uncomment in config)
- **iOS simulator:** Use `localhost` (uncomment in config)

## ⚠️ Important Notes

- Make sure your backend server is running on port 8000
- Ensure your computer and phone are on the same WiFi network
- The port number (8000) doesn't change - only the IP address









