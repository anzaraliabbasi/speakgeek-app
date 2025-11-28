import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';

import 'package:flutter_animate/flutter_animate.dart';

class AccentSelectionScreen extends StatefulWidget {
  const AccentSelectionScreen({super.key});

  @override
  State<AccentSelectionScreen> createState() => _AccentSelectionScreenState();
}

class _AccentSelectionScreenState extends State<AccentSelectionScreen> {
  String? _selectedAccent;

  final List<Accent> _accents = [
    Accent(
      code: 'en-US',
      name: 'American English',
      flag: '🇺🇸',
      description: 'Standard American accent',
      region: 'United States',
      isAvailable: true,
    ),
    Accent(
      code: 'en-GB',
      name: 'British English',
      flag: '🇬🇧',
      description: 'Received Pronunciation',
      region: 'United Kingdom',
      isAvailable: true,
    ),
    Accent(
      code: 'en-AU',
      name: 'Australian English',
      flag: '🇦🇺',
      description: 'Australian accent',
      region: 'Australia',
      isAvailable: false,
    ),
    Accent(
      code: 'en-CA',
      name: 'Canadian English',
      flag: '🇨🇦',
      description: 'Canadian accent',
      region: 'Canada',
      isAvailable: false,
    ),
    Accent(
      code: 'en-IN',
      name: 'Indian English',
      flag: '🇮🇳',
      description: 'Indian English accent',
      region: 'India',
      isAvailable: false,
    ),
    Accent(
      code: 'en-ZA',
      name: 'South African English',
      flag: '🇿🇦',
      description: 'South African accent',
      region: 'South Africa',
      isAvailable: false,
    ),
  ];

  void _selectAccent(String accentCode) {
    final accent = _accents.firstWhere((acc) => acc.code == accentCode);
    if (accent.isAvailable) {
      setState(() {
        _selectedAccent = accentCode;
      });
    }
  }

  Future<void> _completeSetup() async {
    if (_selectedAccent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an accent'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      print('DEBUG: Accent selected: $_selectedAccent');
      final appState = context.read<AppState>();
      
      // Update user preferences first
      await appState.updateUserPreferences(accent: _selectedAccent);
      print('DEBUG: User preferences updated successfully');
      
      // Complete onboarding
      await appState.completeOnboarding();
      print('DEBUG: Onboarding completed successfully');
      
      // Navigate to home immediately using go() method
      print('DEBUG: Navigating to home');
      if (mounted) {
        context.go('/home');
      }
      
    } catch (e) {
      print('DEBUG: Error in accent selection: $e');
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
    print('DEBUG: AccentSelectionScreen build - AppState isLoggedIn: ${appState.isLoggedIn}');
    print('DEBUG: AccentSelectionScreen build - AppState hasCompletedOnboarding: ${appState.hasCompletedOnboarding}');
    print('DEBUG: AccentSelectionScreen build - AppState currentUser: ${appState.currentUser?.name}');
    print('DEBUG: AccentSelectionScreen build - Current route: ${GoRouterState.of(context).uri.path}');
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Accent'),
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
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(
                      Icons.record_voice_over,
                      size: 60,
                      color: Colors.white,
                    ).animate().scale(duration: 600.ms),
                    const SizedBox(height: 16),
                    const Text(
                      'Choose Your Accent',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: 8),
                    const Text(
                      'Select the accent you want to practice',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                      textAlign: TextAlign.center,
                    ).animate().fadeIn(delay: 400.ms),
                  ],
                ),
              ),

              // Accent list
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  child: ListView.builder(
                    itemCount: _accents.length,
                    itemBuilder: (context, index) {
                      final accent = _accents[index];
                      final isSelected = _selectedAccent == accent.code;
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: GestureDetector(
                          onTap: () => _selectAccent(accent.code),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF2196F3) : Colors.white,
                              borderRadius: BorderRadius.circular(12),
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
                                Row(
                                  children: [
                                    Text(
                                      accent.flag,
                                      style: const TextStyle(fontSize: 32),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            accent.name,
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: isSelected ? Colors.white : Colors.black87,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            accent.description,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: isSelected ? Colors.white70 : Colors.grey[600],
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            accent.region,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: isSelected ? Colors.white60 : Colors.grey[500],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isSelected)
                                      const Icon(
                                        Icons.check_circle,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                  ],
                                ),
                                if (!accent.isAvailable)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.orange,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Coming Soon',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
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
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Complete setup button
              Container(
                padding: const EdgeInsets.all(24),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _selectedAccent != null ? _completeSetup : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2196F3),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Complete Setup',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Accent {
  final String code;
  final String name;
  final String flag;
  final String description;
  final String region;
  final bool isAvailable;

  Accent({
    required this.code,
    required this.name,
    required this.flag,
    required this.description,
    required this.region,
    required this.isAvailable,
  });
} 