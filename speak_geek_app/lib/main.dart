import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

// Models
import 'models/app_state.dart';

// Screens
import 'screens/auth_screen.dart';
import 'screens/language_selection_screen.dart';
import 'screens/accent_selection_screen.dart';
import 'screens/home_screen.dart';
import 'screens/speaking_practice_screen.dart';
import 'screens/listening_practice_screen.dart';
import 'screens/ai_chat_screen.dart';
import 'screens/progress_tracker_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/ielts_book_screen.dart';
import 'screens/pdf_viewer_screen.dart';
import 'screens/ielts_test_question_screen.dart';

// Services
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize services
  final storageService = StorageService();
  final apiService = ApiService();
  final authService = AuthService(apiService, storageService);
  
  // Check if user is logged in
  final isLoggedIn = await authService.isLoggedIn();
  final hasCompletedOnboarding = await storageService.getHasCompletedOnboarding();
  
  print('DEBUG: Main - Is logged in: $isLoggedIn');
  print('DEBUG: Main - Has completed onboarding: $hasCompletedOnboarding');
  
  runApp(MyApp(
    isLoggedIn: isLoggedIn,
    hasCompletedOnboarding: hasCompletedOnboarding,
    authService: authService,
    apiService: apiService,
    storageService: storageService,
  ));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  final bool hasCompletedOnboarding;
  final AuthService authService;
  final ApiService apiService;
  final StorageService storageService;

  const MyApp({
    super.key,
    required this.isLoggedIn,
    required this.hasCompletedOnboarding,
    required this.authService,
    required this.apiService,
    required this.storageService,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>(
          create: (context) => AppState(
            authService: authService,
            apiService: apiService,
            storageService: storageService,
          ),
        ),
        Provider<AuthService>.value(value: authService),
        Provider<ApiService>.value(value: apiService),
        Provider<StorageService>.value(value: storageService),
      ],
      child: Consumer<AppState>(
        builder: (context, appState, child) {
          return MaterialApp.router(
            title: 'SpeakGeek',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              primarySwatch: Colors.blue,
              primaryColor: const Color(0xFF2196F3),
              scaffoldBackgroundColor: Colors.white,
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF2196F3),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              inputDecorationTheme: InputDecorationTheme(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2196F3), width: 2),
                ),
              ),
            ),
            routerConfig: _createRouter(),
          );
        },
      ),
    );
  }

  GoRouter _createRouter() {
    return GoRouter(
      initialLocation: _getInitialRoute(),
      redirect: (context, state) {
        final appState = Provider.of<AppState>(context, listen: false);
        final isLoggedIn = appState.isLoggedIn;
        final hasCompletedOnboarding = appState.hasCompletedOnboarding;
        final selectedLanguage = appState.currentUser?.selectedLanguage;
        final selectedAccent = appState.currentUser?.selectedAccent;

        final isAuthRoute = state.matchedLocation == '/auth';
        final isLanguageRoute = state.matchedLocation == '/language-selection';
        final isAccentRoute = state.matchedLocation == '/accent-selection';
        final isOnboardingRoute = isLanguageRoute || isAccentRoute;

        print('DEBUG: Router redirect - Current location: ${state.matchedLocation}');
        print('DEBUG: Router redirect - Is logged in: $isLoggedIn');
        print('DEBUG: Router redirect - Has completed onboarding: $hasCompletedOnboarding');
        print('DEBUG: Router redirect - Selected language: $selectedLanguage');
        print('DEBUG: Router redirect - Selected accent: $selectedAccent');

        // Not logged in: always go to /auth (unless already there)
        if (!isLoggedIn && !isAuthRoute) {
          print('DEBUG: Router redirect - Redirecting to auth');
          return '/auth';
        }

        // Logged in, onboarding NOT complete:
        if (isLoggedIn && !hasCompletedOnboarding) {
          // If no language selected and not on language route, go to language selection
          if ((selectedLanguage == null || selectedLanguage.isEmpty) && !isLanguageRoute) {
            print('DEBUG: Router redirect - Redirecting to language selection');
            return '/language-selection';
          }

          // If language selected but no accent and not on accent route, go to accent selection
          if (selectedLanguage != null && selectedLanguage.isNotEmpty && 
              (selectedAccent == null || selectedAccent.isEmpty) && !isAccentRoute) {
            print('DEBUG: Router redirect - Redirecting to accent selection');
            return '/accent-selection';
          }

          // If both language and accent are selected but onboarding not complete, 
          // stay on accent route to complete onboarding
          if (selectedLanguage != null && selectedLanguage.isNotEmpty && 
              selectedAccent != null && selectedAccent.isNotEmpty && !isAccentRoute) {
            print('DEBUG: Router redirect - Both language and accent selected, staying on accent selection');
            return '/accent-selection';
          }
        }

        // Logged in, onboarding complete, but stuck in onboarding/auth routes → go home
        if (isLoggedIn && hasCompletedOnboarding && (isAuthRoute || isOnboardingRoute)) {
          print('DEBUG: Router redirect - Redirecting to home');
          return '/home';
        }

        // No redirect needed
        print('DEBUG: Router redirect - No redirect needed');
        return null;
      },
      routes: [
        GoRoute(
          path: '/auth',
          builder: (context, state) => const AuthScreen(),
        ),
        GoRoute(
          path: '/language-selection',
          builder: (context, state) => const LanguageSelectionScreen(),
        ),
        GoRoute(
          path: '/accent-selection',
          builder: (context, state) => const AccentSelectionScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/ielts-book',
          builder: (context, state) => const IeltsBookScreen(),
        ),
        GoRoute(
          path: '/ielts-test-question',
          builder: (context, state) => const IeltsTestQuestionScreen(),
        ),
        GoRoute(
          path: '/speaking-practice',
          builder: (context, state) => const SpeakingPracticeScreen(),
        ),
        GoRoute(
          path: '/listening-practice',
          builder: (context, state) => const ListeningPracticeScreen(),
        ),
        GoRoute(
          path: '/ai-chat',
          builder: (context, state) => const AiChatScreen(),
        ),
        GoRoute(
          path: '/progress-tracker',
          builder: (context, state) => const ProgressTrackerScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
        GoRoute(
          path: '/pdf-viewer',
          builder: (context, state) {
            final extra = state.extra;
            if (extra is PdfRouteData) {
              return PdfViewerScreen(
                pdfPath: extra.pdfPath,
                audioPath: extra.audioPath,
                isAsset: extra.isAsset,
              );
            }
            return const Scaffold(
              body: Center(child: Text('Invalid PDF route data')),
            );
          },
        ),
      ],
    );
  }

  String _getInitialRoute() {
    // Use the parameters passed to MyApp instead of creating a new AppState
    if (!isLoggedIn) {
      return '/auth';
    } else if (!hasCompletedOnboarding) {
      return '/language-selection';
    } else {
      return '/home';
    }
  }
}
