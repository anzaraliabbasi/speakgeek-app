/// App Configuration
/// 
/// IMPORTANT: When switching WiFi networks, update the BACKEND_IP below
/// with your computer's new IP address.
/// 
/// To find your IP address:
/// - Linux: Run `ip addr show` and look for your WiFi adapter
/// - Windows: Run `ipconfig` and look for your WiFi adapter
/// - Mac: Run `ifconfig` and look for your WiFi adapter
class AppConfig {
  // Backend IP address - CHANGE THIS when switching WiFi networks
  // Format: 'http://192.168.X.X:8000'
  static const String backendIp = '192.168.110.16'; // ⬅️ UPDATE THIS IP
  
  // Backend port (usually 8000)
  static const int backendPort = 8000;
  
  // Full backend URL
  static String get baseUrl => 'http://$backendIp:$backendPort';
  
  // Alternative IPs for different scenarios (uncomment if needed)
  // static const String backendIp = '192.168.110.16'; // Alternative WiFi
  // static const String backendIp = '10.0.2.2'; // Android emulator
  // static const String backendIp = 'localhost'; // iOS simulator
}


