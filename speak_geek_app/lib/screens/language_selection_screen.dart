import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';

import 'package:flutter_animate/flutter_animate.dart';

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String? _selectedLanguage;

  final List<Language> _languages = [
    Language(
      code: 'en',
      name: 'English',
      flag: '🇺🇸',
      description: 'Most widely spoken language',
      isAvailable: true,
    ),
    Language(
      code: 'es',
      name: 'Spanish',
      flag: '🇪🇸',
      description: 'Second most spoken language',
      isAvailable: false,
    ),
    Language(
      code: 'fr',
      name: 'French',
      flag: '🇫🇷',
      description: 'Language of love and diplomacy',
      isAvailable: false,
    ),
    Language(
      code: 'de',
      name: 'German',
      flag: '🇩🇪',
      description: 'Language of precision and engineering',
      isAvailable: false,
    ),
    Language(
      code: 'it',
      name: 'Italian',
      flag: '🇮🇹',
      description: 'Language of art and culture',
      isAvailable: false,
    ),
    Language(
      code: 'pt',
      name: 'Portuguese',
      flag: '🇵🇹',
      description: 'Language of exploration',
      isAvailable: false,
    ),
  ];

  void _selectLanguage(String languageCode) {
    final language = _languages.firstWhere((lang) => lang.code == languageCode);
    if (language.isAvailable) {
      setState(() {
        _selectedLanguage = languageCode;
      });
      print('DEBUG: Language selected: $languageCode');
    }
  }

  void _continueToAccentSelection() async {
    if (_selectedLanguage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a language'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      print('DEBUG: Language selected: $_selectedLanguage');
      final appState = context.read<AppState>();
      
      // Update user preferences first
      await appState.updateUserPreferences(language: _selectedLanguage);
      print('DEBUG: User preferences updated successfully');
      
      // Navigate using GoRouter with go() method
      print('DEBUG: Navigating to accent selection');
      if (mounted) {
        context.go('/accent-selection');
      }
      
    } catch (e) {
      print('DEBUG: Error in language selection: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Debug AppState on build
    final appState = context.read<AppState>();
    print('DEBUG: LanguageSelectionScreen build - AppState isLoggedIn: ${appState.isLoggedIn}');
    print('DEBUG: LanguageSelectionScreen build - AppState hasCompletedOnboarding: ${appState.hasCompletedOnboarding}');
    print('DEBUG: LanguageSelectionScreen build - AppState currentUser: ${appState.currentUser?.name}');
    print('DEBUG: LanguageSelectionScreen build - Current route: ${GoRouterState.of(context).uri.path}');
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Language'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF2196F3),
              Color(0xFF1976D2),
              Colors.white,
            ],
            stops: [0.0, 0.3, 0.8],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 12), // Reduced padding
                child: Column(
                  children: [
                    const Icon(
                      Icons.language,
                      size: 40, // Reduced from 50
                      color: Colors.white,
                    ).animate().scale(duration: 600.ms),
                    const SizedBox(height: 8), // Reduced from 12
                    const Text(
                      'Choose Your Language',
                      style: TextStyle(
                        fontSize: 20, // Reduced from 24
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: 4), // Reduced from 6
                    const Text(
                      'Select the language you want to practice',
                      style: TextStyle(
                        fontSize: 12, // Reduced from 14
                        color: Colors.white70,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 400.ms),
                  ],
                ),
              ),

              // Language grid
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.8, // Much shorter cards to prevent overflow
                    ),
                    itemCount: _languages.length,
                    itemBuilder: (context, index) {
                      final language = _languages[index];
                      final isSelected = _selectedLanguage == language.code;
                      
                      return GestureDetector(
                        onTap: () => _selectLanguage(language.code),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF2196F3) : Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            border: isSelected
                                ? Border.all(color: const Color(0xFF2196F3), width: 3)
                                : null,
                          ),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(8.0), // Reduced padding
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      language.flag,
                                      style: const TextStyle(fontSize: 28), // Reduced flag size
                                    ),
                                    const SizedBox(height: 4), // Reduced spacing
                                    Text(
                                      language.name,
                                      style: TextStyle(
                                        fontSize: 14, // Reduced font size
                                        fontWeight: FontWeight.bold,
                                        color: isSelected ? Colors.white : Colors.black87,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 2), // Minimal spacing
                                    Text(
                                      language.description,
                                      style: TextStyle(
                                        fontSize: 9, // Smaller font
                                        color: isSelected ? Colors.white70 : Colors.grey[600],
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 1, // Only one line
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (!language.isAvailable)
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.orange,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Coming Soon',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ).animate().scale(
                          duration: 200.ms,
                          curve: Curves.easeInOut,
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Continue button
              Container(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16), // Reduced padding
                child: Column(
                  children: [
                    
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _selectedLanguage != null ? _continueToAccentSelection : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _selectedLanguage != null
                              ? const Color(0xFF2196F3) 
                              : Colors.grey,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12), // Reduced from 14
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Consumer<AppState>(
                          builder: (context, appState, child) {
                            if (appState.isLoading) {
                              return const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 16, // Reduced from 18
                                    height: 16, // Reduced from 18
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  SizedBox(width: 8), // Reduced from 10
                                  Text(
                                    'Processing...',
                                    style: TextStyle(
                                      fontSize: 14, // Reduced from 16
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              );
                            }
                            return Text(
                              _selectedLanguage != null 
                                  ? 'Continue to Accent Selection' 
                                  : 'Please Select a Language',
                              style: const TextStyle(
                                fontSize: 14, // Reduced from 16
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Language {
  final String code;
  final String name;
  final String flag;
  final String description;
  final bool isAvailable;

  Language({
    required this.code,
    required this.name,
    required this.flag,
    required this.description,
    required this.isAvailable,
  });
} 