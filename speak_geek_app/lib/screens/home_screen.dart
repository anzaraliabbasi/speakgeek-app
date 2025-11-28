import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../services/api_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _progressData;
  bool _isLoadingStats = false;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  void refreshStats() {
    _loadStats();
  }

  Future<void> _loadStats() async {
    if (!mounted) return;
    
    setState(() {
      _isLoadingStats = true;
    });

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      print('DEBUG: Home - Loading progress stats...');
      
      // Ensure auth token is set
      final token = await apiService.getAuthToken();
      if (token == null) {
        print('DEBUG: Home - No auth token found');
        throw Exception('Not authenticated');
      }
      print('DEBUG: Home - Auth token found, calling getProgress()');
      
      _progressData = await apiService.getProgress();
      print('DEBUG: Home - Progress data loaded: $_progressData');
      
      if (_progressData == null || _progressData!.isEmpty) {
        print('DEBUG: Home - Progress data is null or empty');
        _progressData = {
          'total_practices': 0,
          'this_week': 0,
          'best_score': 0,
        };
      }
    } catch (e) {
      print('Error loading stats: $e');
      print('Error type: ${e.runtimeType}');
      // Set default values if error
      _progressData = {
        'total_practices': 0,
        'this_week': 0,
        'best_score': 0,
      };
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStats = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Show confirmation dialog when back button is pressed
        final shouldPop = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Exit App'),
            content: const Text('Are you sure you want to exit the app?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Exit'),
              ),
            ],
          ),
        );
        return shouldPop ?? false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SpeakGeek'),
          backgroundColor: const Color(0xFF2196F3),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.person),
              onPressed: () => context.go('/profile'),
            ),
          ],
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
              stops: [0.0, 0.2, 0.6],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Welcome section
                Container(
                  padding: const EdgeInsets.all(24),
                  child: Consumer<AppState>(
                    builder: (context, appState, child) {
                      final user = appState.currentUser;
                      return Column(
                        children: [
                          const Icon(
                            Icons.waving_hand,
                            size: 40,
                            color: Colors.white,
                          ).animate().scale(duration: 1000.ms),
                          const SizedBox(height: 12),
                          Text(
                            'Welcome, ${user?.name ?? 'User'}!',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ready to improve your pronunciation?',
                            style: const TextStyle(
                              fontSize: 16,
                              color: Colors.white70,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      );
                    },
                  ),
                ),

                // Modules grid
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.1,
                      children: [
                        _buildModuleCard(
                          context,
                          icon: Icons.mic,
                          title: 'Speaking Practice',
                          subtitle: 'Record & analyze',
                          color: const Color(0xFF4CAF50),
                          onTap: () => context.go('/speaking-practice'),
                          delay: 200,
                        ),
                        _buildModuleCard(
                          context,
                          icon: Icons.headphones,
                          title: 'Listening Practice',
                          subtitle: 'Audio exercises',
                          color: const Color(0xFF2196F3),
                          onTap: () => context.go('/listening-practice'),
                          delay: 400,
                        ),
                        _buildModuleCard(
                          context,
                          icon: Icons.book,
                          title: 'IELTS Book',
                          subtitle: 'PDFs & audio',
                          color: const Color(0xFF3F51B5),
                          onTap: () => context.go('/ielts-book'),
                          delay: 500,
                        ),
                        _buildModuleCard(
                          context,
                          icon: Icons.chat_bubble,
                          title: 'AI Chat Tutor',
                          subtitle: 'Conversation practice',
                          color: const Color(0xFF9C27B0),
                          onTap: () => context.go('/ai-chat'),
                          delay: 600,
                        ),
                        _buildModuleCard(
                          context,
                          icon: Icons.analytics,
                          title: 'Progress Tracker',
                          subtitle: 'View your stats',
                          color: const Color(0xFFFF9800),
                          onTap: () => context.go('/progress-tracker'),
                          delay: 800,
                        ),
                      ],
                    ),
                  ),
                ),

                // Quick stats
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Consumer<AppState>(
                    builder: (context, appState, child) {
                      final totalPractices = _progressData?['total_practices'] ?? 0;
                      final thisWeek = _progressData?['this_week'] ?? 0;
                      final bestScore = _progressData?['best_score'] ?? 0;
                      
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: _isLoadingStats
                            ? const Center(child: Padding(
                                padding: EdgeInsets.all(8.0),
                                child: CircularProgressIndicator(),
                              ))
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatItem(
                                    icon: Icons.fitness_center,
                                    label: 'Total',
                                    value: totalPractices.toString(),
                                    color: const Color(0xFF4CAF50),
                                  ),
                                  _buildStatItem(
                                    icon: Icons.trending_up,
                                    label: 'This Week',
                                    value: thisWeek.toString(),
                                    color: const Color(0xFF2196F3),
                                  ),
                                  _buildStatItem(
                                    icon: Icons.star,
                                    label: 'Best Score',
                                    value: '$bestScore%',
                                    color: const Color(0xFFFF9800),
                                  ),
                                ],
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
    required int delay,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: color,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ).animate().scale(
        duration: 600.ms,
        delay: Duration(milliseconds: delay),
        curve: Curves.easeOutBack,
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 24,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
} 