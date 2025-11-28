import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

class StorageService {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  // Secure storage keys
  static const String _authTokenKey = 'auth_token';
  static const String _userKey = 'user_data';
  
  // Shared preferences keys
  static const String _hasCompletedOnboardingKey = 'has_completed_onboarding';


  // Auth token management
  Future<void> setAuthToken(String token) async {
    await _secureStorage.write(key: _authTokenKey, value: token);
  }

  Future<String?> getAuthToken() async {
    return await _secureStorage.read(key: _authTokenKey);
  }

  Future<void> clearAuthToken() async {
    await _secureStorage.delete(key: _authTokenKey);
  }

  // User data management
  Future<void> setUser(User user) async {
    final userJson = jsonEncode(user.toJson());
    await _secureStorage.write(key: _userKey, value: userJson);
  }

  Future<User?> getUser() async {
    final userJson = await _secureStorage.read(key: _userKey);
    if (userJson != null) {
      return User.fromJson(jsonDecode(userJson));
    }
    return null;
  }

  Future<void> clearUser() async {
    await _secureStorage.delete(key: _userKey);
  }

  // Onboarding management
  Future<void> setHasCompletedOnboarding(bool completed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hasCompletedOnboardingKey, completed);
  }

  Future<bool> getHasCompletedOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasCompletedOnboardingKey) ?? false;
  }





  // Clear all data (for logout)
  Future<void> clearAllData() async {
    await _secureStorage.deleteAll();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Clear data for fresh start
  Future<void> clearForFreshStart() async {
    print('🧹 Clearing all app data for fresh start...');
    await clearAllData();
    print('✅ App data cleared successfully');
  }
} 