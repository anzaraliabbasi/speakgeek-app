import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import '../config/app_config.dart';

class ApiService {
  static String get baseUrl => AppConfig.baseUrl; // Get from config file
  
  final Dio _dio = Dio();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _authToken;

  ApiService() {
    _dio.options.baseUrl = baseUrl;
    _dio.options.connectTimeout = const Duration(seconds: 30);
    _dio.options.receiveTimeout = const Duration(seconds: 30);
    
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (_authToken != null) {
          options.headers['Authorization'] = 'Bearer $_authToken';
        }
        handler.next(options);
      },
      onError: (error, handler) {
        print('API Error: ${error.message}');
        handler.next(error);
      },
    ));
  }

  void setAuthToken(String token) {
    _authToken = token;
    print('DEBUG: Auth token set in API service');
  }

  void clearAuthToken() {
    _authToken = null;
  }

  Future<String?> getAuthToken() async {
    try {
      // Try to get token from secure storage
      final token = await _secureStorage.read(key: 'auth_token');
      if (token != null) {
        _authToken = token; // Cache it
        print('DEBUG: Auth token loaded from storage');
        return token;
      }
    } catch (e) {
      print('Error loading auth token from storage: $e');
    }
    return _authToken; // Return cached token if available
  }



  // Auth endpoints
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      print('DEBUG: API - Attempting login for: $email');
      print('DEBUG: API - Base URL: $baseUrl');
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      
      print('DEBUG: API - Login successful: ${response.statusCode}');
      final data = response.data;
      setAuthToken(data['access_token']);
      return data;
    } catch (e) {
      print('DEBUG: API - Login error: $e');
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    try {
      print('DEBUG: API - Attempting registration for: $email');
      print('DEBUG: API - Base URL: $baseUrl');
      final response = await _dio.post('/auth/register', data: {
        'name': name,
        'email': email,
        'password': password,
      });
      
      print('DEBUG: API - Registration successful: ${response.statusCode}');
      final data = response.data;
      setAuthToken(data['access_token']);
      return data;
    } catch (e) {
      print('DEBUG: API - Registration error: $e');
      throw _handleError(e);
    }
  }

  Future<User> getCurrentUser() async {
    try {
      final response = await _dio.get('/auth/me');
      return User.fromJson(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<User> updateUser(User user) async {
    try {
      print('DEBUG: API - Updating user: ${user.name}');
      print('DEBUG: API - User data: ${user.toJson()}');
      final response = await _dio.put('/auth/me', data: user.toJson());
      print('DEBUG: API - Update user response: ${response.statusCode}');
      return User.fromJson(response.data);
    } catch (e) {
      print('DEBUG: API - Error updating user: $e');
      throw _handleError(e);
    }
  }

  // Speaking practice endpoints
  Future<List<Map<String, dynamic>>> getTopics() async {
    try {
      final response = await _dio.get('/speaking/topics');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<String>> getSentencesByTopic(String topic) async {
    try {
      final response = await _dio.get('/speaking/sentences/$topic');
      return List<String>.from(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> analyzeSpeech(File audioFile, String targetSentence) async {
    try {
      final formData = FormData.fromMap({
        'audio': await MultipartFile.fromFile(audioFile.path),
        'target_sentence': targetSentence,
      });
      
      final response = await _dio.post('/speaking/analyze', data: formData);
      return response.data;
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Listening practice endpoints
  Future<List<Map<String, dynamic>>> getListeningExercises() async {
    try {
      final response = await _dio.get('/listening/exercises');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> checkListeningAnswer(
    String exerciseId, 
    String userAnswer
  ) async {
    try {
      final response = await _dio.post('/listening/check', queryParameters: {
        'exercise_id': exerciseId,
        'user_answer': userAnswer,
      });
      return response.data;
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Listening practice: fetch transcript JSON that shares the same basename as the audio file
  Future<String?> getAudioTranscript(String audioPathOrUrl) async {
    try {
      // audioPathOrUrl may be like "/audio/foo.wav"; convert to "/audio/foo.json"
      final transcriptPath = audioPathOrUrl
          .replaceFirst(RegExp(r"\.(wav|mp3|m4a|ogg|flac)(\?.*)?$", caseSensitive: false), ".json");

      final response = await _dio.get(transcriptPath);

      // Expecting JSON like { "transcript": "..." } but also support plain string
      if (response.data is Map<String, dynamic>) {
        final map = response.data as Map<String, dynamic>;
        if (map.containsKey('transcript')) {
          return map['transcript']?.toString();
        }
      }
      // Fallback: try toString of data
      return response.data?.toString();
    } catch (e) {
      // Swallow errors and return null so UI can fallback gracefully
      return null;
    }
  }

  // Realtime transcription support (Whisper on backend)
  Future<bool> isWhisperAvailable() async {
    try {
      final response = await _dio.get('/speaking/whisper_available');
      if (response.data is Map<String, dynamic>) {
        return (response.data['available'] == true);
      }
      if (response.data is bool) return response.data as bool;
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<String> transcribeSnippet(File audioFile) async {
    try {
      final formData = FormData.fromMap({
        'audio': await MultipartFile.fromFile(audioFile.path),
      });
      final response = await _dio.post('/speaking/transcribe_snippet', data: formData);
      if (response.data is Map<String, dynamic>) {
        final map = response.data as Map<String, dynamic>;
        final txt = map['text'] ?? map['transcript'] ?? '';
        return txt?.toString() ?? '';
      }
      return response.data?.toString() ?? '';
    } catch (e) {
      return '';
    }
  }

  // AI Chat endpoints
  Future<Map<String, dynamic>> sendChatMessage(String message, {String? audioPath}) async {
    try {
      Map<String, dynamic> data = {'message': message};
      
      if (audioPath != null) {
        data['audio'] = await MultipartFile.fromFile(audioPath);
      }
      
      final formData = FormData.fromMap(data);
      final response = await _dio.post('/chat/send', data: formData);
      return response.data;
    } catch (e) {
      throw _handleError(e);
    }
  }

  // Progress tracking endpoints
  Future<Map<String, dynamic>> getProgress() async {
    try {
      // Ensure auth token is loaded
      await getAuthToken();
      print('DEBUG: API - Calling /progress/summary');
      final response = await _dio.get('/progress/summary');
      print('DEBUG: API - Progress response: ${response.statusCode}, data: ${response.data}');
      return response.data;
    } catch (e) {
      print('DEBUG: API - Error in getProgress: $e');
      throw _handleError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getPracticeHistory() async {
    try {
      // Ensure auth token is loaded
      await getAuthToken();
      print('DEBUG: API - Calling /progress/history');
      final response = await _dio.get('/progress/history');
      print('DEBUG: API - History response: ${response.statusCode}, items: ${response.data.length}');
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      print('DEBUG: API - Error in getPracticeHistory: $e');
      throw _handleError(e);
    }
  }

  Exception _handleError(dynamic error) {
    if (error is DioException) {
      if (error.response != null) {
        final statusCode = error.response!.statusCode;
        final message = error.response!.data['detail'] ?? 'An error occurred';
        
        switch (statusCode) {
          case 400:
            return Exception(message);
          case 401:
            // Clear invalid token and redirect to auth
            clearAuthToken();
            return Exception('Session expired. Please login again.');
          case 403:
            // Clear invalid token and redirect to auth
            clearAuthToken();
            return Exception('Access denied. Please login again.');
          case 404:
            return Exception('Resource not found');
          case 422:
            return Exception('Validation error: $message');
          case 500:
            return Exception('Server error: $message');
          default:
            return Exception(message);
        }
      } else if (error.type == DioExceptionType.connectionTimeout) {
        return Exception('Connection timeout. Please check your internet connection.');
      } else if (error.type == DioExceptionType.receiveTimeout) {
        return Exception('Request timeout. Please try again.');
      } else if (error.type == DioExceptionType.connectionError) {
        return Exception('Network error. Please check your internet connection.');
      } else {
        return Exception('Network error: ${error.message}');
      }
    }
    return Exception('An unexpected error occurred');
  }
} 