// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:speak_geek_app/services/api_service.dart';
import 'package:speak_geek_app/services/auth_service.dart';
import 'package:speak_geek_app/services/storage_service.dart';

import 'package:speak_geek_app/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Create mock services for testing
    final storageService = StorageService();
    final apiService = ApiService();
    final authService = AuthService(apiService, storageService);
    
    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(
      isLoggedIn: false,
      hasCompletedOnboarding: false,
      authService: authService,
      apiService: apiService,
      storageService: storageService,
    ));

    // Verify that the app builds without errors
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
