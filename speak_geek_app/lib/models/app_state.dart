import 'package:flutter/foundation.dart';
import 'user.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class AppState extends ChangeNotifier {
  final AuthService authService;
  final ApiService apiService;
  final StorageService storageService;

  User? _currentUser;
  bool _isLoading = false;
  String? _error;
  bool _hasCompletedOnboarding = false;

  AppState({
    required this.authService,
    required this.apiService,
    required this.storageService,
  }) {
    print('DEBUG: AppState - Constructor called');
    _initialize();
  }

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _currentUser != null;
  bool get hasCompletedOnboarding => _hasCompletedOnboarding;

  Future<void> _initialize() async {
    print('DEBUG: AppState - Initializing...');
    _hasCompletedOnboarding = await storageService.getHasCompletedOnboarding();
    print('DEBUG: AppState - Has completed onboarding: $_hasCompletedOnboarding');
    
    if (await authService.isLoggedIn()) {
      print('DEBUG: AppState - User is logged in, loading current user...');
      await _loadCurrentUser();
      
      // After loading user, check if onboarding should be considered complete
      if (_currentUser != null) {
        final hasLanguage = _currentUser!.selectedLanguage != null && _currentUser!.selectedLanguage!.isNotEmpty;
        final hasAccent = _currentUser!.selectedAccent != null && _currentUser!.selectedAccent!.isNotEmpty;
        
        if (hasLanguage && hasAccent && !_hasCompletedOnboarding) {
          print('DEBUG: AppState - User has both language and accent but onboarding not marked complete, completing now');
          await completeOnboarding();
        }
      }
    } else {
      print('DEBUG: AppState - User is not logged in');
      // Ensure state is consistent when not logged in
      _currentUser = null;
      _hasCompletedOnboarding = false;
    }
    print('DEBUG: AppState - Initialization complete');
    notifyListeners();
  }

  Future<void> _loadCurrentUser() async {
    try {
      _setLoading(true);
      
      // First try to load from storage
      final storedUser = await storageService.getUser();
      if (storedUser != null) {
        _currentUser = storedUser;
        print('DEBUG: AppState - User loaded from storage: ${_currentUser?.name}');
      }
      
      // Then refresh from API to get latest data
      final user = await authService.getCurrentUser();
      _currentUser = user;
      print('DEBUG: AppState - User refreshed from API: ${_currentUser?.name}');
      
      // Save updated user to storage
      await storageService.setUser(_currentUser!);
      
      _error = null;
    } catch (e) {
      print('DEBUG: AppState - Error loading current user: $e');
      _error = e.toString();
      
      // If it's an authentication error, logout the user
      if (e.toString().contains('Session expired') || 
          e.toString().contains('Access denied') ||
          e.toString().contains('Please login again')) {
        await logout();
      }
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login(String email, String password) async {
    try {
      _setLoading(true);
      _error = null;
      
      final user = await authService.login(email, password);
      _currentUser = user;
      
      // Check if user has completed onboarding
      _hasCompletedOnboarding = await storageService.getHasCompletedOnboarding();
      
      // If user has both language and accent but onboarding is not marked complete, complete it
      if (_currentUser != null) {
        final hasLanguage = _currentUser!.selectedLanguage != null && _currentUser!.selectedLanguage!.isNotEmpty;
        final hasAccent = _currentUser!.selectedAccent != null && _currentUser!.selectedAccent!.isNotEmpty;
        
        if (hasLanguage && hasAccent && !_hasCompletedOnboarding) {
          print('DEBUG: AppState - User has both language and accent but onboarding not marked complete, completing now');
          await completeOnboarding();
        }
      }
      
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> register(String name, String email, String password) async {
    try {
      print('DEBUG: AppState - Starting registration...');
      _setLoading(true);
      _error = null;
      
      final user = await authService.register(name, email, password);
      _currentUser = user;
      print('DEBUG: AppState - User registered: ${user.name}');
      
      // New users start with onboarding not completed
      _hasCompletedOnboarding = false;
      print('DEBUG: AppState - Onboarding set to false');
      
      // Ensure onboarding state is saved
      await storageService.setHasCompletedOnboarding(false);
      print('DEBUG: AppState - Onboarding state saved to storage');
      
    } catch (e) {
      print('DEBUG: AppState - Registration error: $e');
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
      print('DEBUG: AppState - Registration complete, loading: $_isLoading');
    }
  }

  Future<void> logout() async {
    try {
      _setLoading(true);
      await authService.logout();
      _currentUser = null;
      _error = null;
      // Reset onboarding state when user logs out
      await storageService.setHasCompletedOnboarding(false);
      _hasCompletedOnboarding = false;
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateUserPreferences({
    String? language,
    String? accent,
  }) async {
    try {
      _setLoading(true);
      _error = null;
      
      print('DEBUG: AppState - Updating user preferences: language=$language, accent=$accent');
      print('DEBUG: AppState - Current user: ${_currentUser?.name}');
      
      if (_currentUser != null) {
        final updatedUser = _currentUser!.copyWith(
          selectedLanguage: language,
          selectedAccent: accent,
          updatedAt: DateTime.now(),
        );
        
        print('DEBUG: AppState - Calling API to update user');
        final responseUser = await apiService.updateUser(updatedUser);
        _currentUser = responseUser;
        print('DEBUG: AppState - User updated successfully: ${_currentUser?.selectedLanguage}, ${_currentUser?.selectedAccent}');
        
        // Save updated user to storage
        await storageService.setUser(_currentUser!);
        print('DEBUG: AppState - User saved to storage');
        
        // Notify listeners to update UI
        notifyListeners();
        print('DEBUG: AppState - Listeners notified');
      } else {
        print('DEBUG: AppState - No current user found');
      }
      
    } catch (e) {
      print('DEBUG: AppState - Error updating user preferences: $e');
      _error = e.toString();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }



  Future<void> completeOnboarding() async {
    print('DEBUG: AppState - Starting completeOnboarding');
    await storageService.setHasCompletedOnboarding(true);
    _hasCompletedOnboarding = true;
    print('DEBUG: AppState - Onboarding completed, hasCompletedOnboarding: $_hasCompletedOnboarding');
    notifyListeners();
    print('DEBUG: AppState - Notified listeners');
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }




} 