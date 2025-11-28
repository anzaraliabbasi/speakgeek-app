import '../models/user.dart';
import 'api_service.dart';
import 'storage_service.dart';

class AuthService {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthService(this._apiService, this._storageService);

  Future<User> login(String email, String password) async {
    try {
      print('DEBUG: AuthService - Starting login for: $email');
      final response = await _apiService.login(email, password);
      
      print('DEBUG: AuthService - Login API call successful');
      
      // Store token securely
      await _storageService.setAuthToken(response['access_token']);
      print('DEBUG: AuthService - Token stored');
      
      // Set token in API service for subsequent calls
      _apiService.setAuthToken(response['access_token']);
      print('DEBUG: AuthService - Token set in API service');
      
      // Get user data from response instead of making another API call
      final user = User.fromJson(response['user']);
      await _storageService.setUser(user);
      print('DEBUG: AuthService - User stored: ${user.name}');
      
      return user;
    } catch (e) {
      print('DEBUG: AuthService - Login error: $e');
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  Future<User> register(String name, String email, String password) async {
    try {
      print('DEBUG: AuthService - Starting registration for: $email');
      final response = await _apiService.register(name, email, password);
      
      print('DEBUG: AuthService - Registration API call successful');
      
      // Store token securely
      await _storageService.setAuthToken(response['access_token']);
      print('DEBUG: AuthService - Token stored');
      
      // Set token in API service for subsequent calls
      _apiService.setAuthToken(response['access_token']);
      print('DEBUG: AuthService - Token set in API service');
      
      // Get user data from response instead of making another API call
      final user = User.fromJson(response['user']);
      await _storageService.setUser(user);
      print('DEBUG: AuthService - User stored: ${user.name}');
      
      return user;
    } catch (e) {
      print('DEBUG: AuthService - Registration error: $e');
      throw Exception('Registration failed: ${e.toString()}');
    }
  }

  Future<void> logout() async {
    try {
      // Clear stored data
      await _storageService.clearAuthToken();
      await _storageService.clearUser();
      
      // Clear API token
      _apiService.clearAuthToken();
    } catch (e) {
      throw Exception('Logout failed: ${e.toString()}');
    }
  }

  Future<bool> isLoggedIn() async {
    try {
      final token = await _storageService.getAuthToken();
      if (token == null) return false;
      
      // Set token in API service
      _apiService.setAuthToken(token);
      
      // Verify token is still valid by getting current user
      await _apiService.getCurrentUser();
      return true;
    } catch (e) {
      // Token is invalid, clear it
      await _storageService.clearAuthToken();
      _apiService.clearAuthToken();
      return false;
    }
  }

  Future<User?> getCurrentUser() async {
    try {
      final token = await _storageService.getAuthToken();
      if (token == null) return null;
      
      _apiService.setAuthToken(token);
      return await _apiService.getCurrentUser();
    } catch (e) {
      return null;
    }
  }


} 