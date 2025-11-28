import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ProgressTrackerScreen extends StatefulWidget {
  const ProgressTrackerScreen({super.key});

  @override
  State<ProgressTrackerScreen> createState() => _ProgressTrackerScreenState();
}

class _ProgressTrackerScreenState extends State<ProgressTrackerScreen> {
  
  bool _isLoading = false;
  Map<String, dynamic>? _progressData;
  List<Map<String, dynamic>> _practiceHistory = [];
  List<Map<String, dynamic>> _scoreTrends = [];

  @override
  void initState() {
    super.initState();
    _loadProgressData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Refresh data when screen becomes visible (but only if we have no data yet to avoid excessive calls)
    if (_progressData == null && !_isLoading) {
      _loadProgressData();
    }
  }

  Future<void> _loadProgressData() async {
    if (!mounted) return;
    
    setState(() {
      _isLoading = true;
    });

    try {
      print('DEBUG: ProgressTracker - Loading progress data...');
      
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      // Ensure auth token is set
      final token = await apiService.getAuthToken();
      if (token == null) {
        print('DEBUG: ProgressTracker - No auth token found');
        throw Exception('Not authenticated');
      }
      print('DEBUG: ProgressTracker - Auth token found');
      
      // Load progress data from API
      _progressData = await apiService.getProgress();
      print('DEBUG: ProgressTracker - Progress data loaded: $_progressData');
      
      _practiceHistory = await apiService.getPracticeHistory();
      print('DEBUG: ProgressTracker - Practice history loaded: ${_practiceHistory.length} items');
      
      // Generate score trends from practice history
      _scoreTrends = _generateScoreTrendsFromHistory();
      print('DEBUG: ProgressTracker - Score trends generated: ${_scoreTrends.length} items');
      
      if (_progressData == null || _progressData!.isEmpty) {
        print('DEBUG: ProgressTracker - Progress data is null or empty');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No progress data available')),
          );
        }
      }
    } catch (e) {
      print('Error loading progress data: $e');
      print('Error type: ${e.runtimeType}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading progress: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> _generateScoreTrendsFromHistory() {
    final List<Map<String, dynamic>> trends = [];
    
    // Take last 7 entries from practice history
    final recentHistory = _practiceHistory.take(7).toList();
    
    for (int i = 0; i < recentHistory.length; i++) {
      final entry = recentHistory[i];
      trends.add({
        'day': _getDayName(i),
        'wer': entry['wer'] ?? 0.0,
        'cer': entry['cer'] ?? 0.0,
        'accent_match': entry['accent_match'] ?? 0.0,
        'pronunciation': entry['pronunciation'] ?? 0.0,
      });
    }
    
    return trends;
  }
  
  String _getDayName(int index) {
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[index % days.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress Tracker'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProgressData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildProgressView(),
    );
  }

  Widget _buildProgressView() {
    if (_progressData == null || _progressData!.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.info_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No progress data available',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _loadProgressData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Container(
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Summary cards
              _buildSummaryCards(),
              const SizedBox(height: 24),

              // Score metrics
              _buildScoreMetrics(),
              const SizedBox(height: 24),

              // Progress chart
              _buildProgressChart(),
              const SizedBox(height: 24),

              // Practice history
              _buildPracticeHistory(),
              const SizedBox(height: 24),

              // Tips section
              _buildTipsSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildSummaryCard(
          title: 'Total Practices',
          value: _progressData!['total_practices'].toString(),
          icon: Icons.fitness_center,
          color: const Color(0xFF4CAF50),
        ),
        _buildSummaryCard(
          title: 'This Week',
          value: _progressData!['this_week'].toString(),
          icon: Icons.calendar_today,
          color: const Color(0xFF2196F3),
        ),
        _buildSummaryCard(
          title: 'Best Score',
          value: '${_progressData!['best_score']}%',
          icon: Icons.star,
          color: const Color(0xFFFF9800),
        ),
        _buildSummaryCard(
          title: 'Streak',
          value: '${_progressData!['streak_days']} days',
          icon: Icons.local_fire_department,
          color: const Color(0xFFE91E63),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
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
          Icon(
            icon,
            size: 32,
            color: color,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ).animate().scale(
      duration: 600.ms,
      curve: Curves.easeOutBack,
    );
  }

  Widget _buildScoreMetrics() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Average Scores',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildMetricRow('WER (Word Error Rate)', _progressData!['wer_average'], isLowerBetter: true),
          _buildMetricRow('CER (Character Error Rate)', _progressData!['cer_average'], isLowerBetter: true),
          _buildMetricRow('Accent Match', _progressData!['accent_match_average'], isLowerBetter: false),
          _buildMetricRow('Pronunciation', _progressData!['pronunciation_average'], isLowerBetter: false),
        ],
      ),
    ).animate().slideY(begin: 0.3, duration: 600.ms, delay: 100.ms);
  }

  Widget _buildMetricRow(String label, double value, {required bool isLowerBetter}) {
    final percentage = (value * 100).round();
    Color color;
    
    if (isLowerBetter) {
      color = value <= 0.1 ? Colors.green : value <= 0.2 ? Colors.orange : Colors.red;
    } else {
      color = value >= 0.9 ? Colors.green : value >= 0.7 ? Colors.orange : Colors.red;
    }
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14),
          ),
          Text(
            '$percentage%',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressChart() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Weekly Progress',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: 20,
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() >= 0 && value.toInt() < _scoreTrends.length) {
                          return Text(_scoreTrends[value.toInt()]['day']);
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: true),
                lineBarsData: [
                  LineChartBarData(
                    spots: _scoreTrends.asMap().entries.map((entry) {
                      final index = entry.key;
                      final trend = entry.value;
                      return FlSpot(index.toDouble(), (trend['pronunciation'] * 100));
                    }).toList(),
                    isCurved: true,
                    color: const Color(0xFF2196F3),
                    barWidth: 3,
                    dotData: FlDotData(show: true),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ).animate().slideY(begin: 0.3, duration: 600.ms, delay: 200.ms);
  }

  Widget _buildPracticeHistory() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Practice History',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ..._practiceHistory.map((practice) => _buildHistoryItem(practice)),
        ],
      ),
    ).animate().slideY(begin: 0.3, duration: 600.ms, delay: 300.ms);
  }

  Widget _buildHistoryItem(Map<String, dynamic> practice) {
    final date = DateTime.parse(practice['date']);
    final score = practice['score'];
    final type = practice['type'];
    final wer = practice['wer'] ?? 0.0;
    final cer = practice['cer'] ?? 0.0;
    final accentMatch = practice['accent_match'] ?? 0.0;
    final pronunciation = practice['pronunciation'] ?? 0.0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                type == 'speaking' ? Icons.mic : Icons.headphones,
                color: const Color(0xFF2196F3),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type == 'speaking' ? 'Speaking Practice' : 'Listening Practice',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${date.day}/${date.month}/${date.year}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: score >= 80 ? Colors.green : score >= 60 ? Colors.orange : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$score%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMiniMetric('WER', '${(wer * 100).round()}%', wer <= 0.1),
              _buildMiniMetric('CER', '${(cer * 100).round()}%', cer <= 0.05),
              _buildMiniMetric('Accent', '${(accentMatch * 100).round()}%', accentMatch >= 0.8),
              _buildMiniMetric('Pron', '${(pronunciation * 100).round()}%', pronunciation >= 0.8),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetric(String label, String value, bool isGood) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isGood ? Colors.green : Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildTipsSection() {
    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tips for Improvement',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildTipItem(
            icon: Icons.trending_up,
            title: 'Consistency is Key',
            description: 'Practice daily, even if just for 10 minutes. Regular practice leads to better results.',
          ),
          _buildTipItem(
            icon: Icons.record_voice_over,
            title: 'Focus on Pronunciation',
            description: 'Pay attention to word stress and intonation patterns.',
          ),
          _buildTipItem(
            icon: Icons.headphones,
            title: 'Listen Actively',
            description: 'Try to understand the context and meaning, not just individual words.',
          ),
          _buildTipItem(
            icon: Icons.repeat,
            title: 'Practice with Native Speakers',
            description: 'Use the AI chat feature to practice conversation regularly.',
          ),
        ],
      ),
    ).animate().slideY(begin: 0.3, duration: 600.ms, delay: 400.ms);
  }

  Widget _buildTipItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: const Color(0xFF2196F3),
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
} 