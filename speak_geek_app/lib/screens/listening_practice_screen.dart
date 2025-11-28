import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/api_service.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:async';

class ListeningPracticeScreen extends StatefulWidget {
  const ListeningPracticeScreen({super.key});

  @override
  State<ListeningPracticeScreen> createState() => _ListeningPracticeScreenState();
}

class _ListeningPracticeScreenState extends State<ListeningPracticeScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TextEditingController _answerController = TextEditingController();
  late final ApiService _apiService;
  
  List<Map<String, dynamic>> _exercises = [];
  int _currentExerciseIndex = 0;
  bool _isLoading = false;
  bool _isPlaying = false;
  bool _isChecking = false;
  
  Map<String, dynamic>? _currentExercise;
  Map<String, dynamic>? _checkResult;
  String? _audioTranscript;
  double? _liveMatchScore;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _loadAuthToken();
    _loadExercises();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      setState(() {
        _isPlaying = state == PlayerState.playing;
      });
    });
    // Add listener to check answer as user types
    _answerController.addListener(_onAnswerChanged);
  }

  Future<void> _loadAuthToken() async {
    try {
      final token = await _apiService.getAuthToken();
      if (token != null) {
        _apiService.setAuthToken(token);
      }
    } catch (e) {
      print('Error loading auth token: $e');
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _answerController.removeListener(_onAnswerChanged);
    _audioPlayer.dispose();
    _answerController.dispose();
    super.dispose();
  }

  void _onAnswerChanged() {
    // Debounce the checking to avoid checking on every keystroke
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      _checkLiveMatch();
    });
  }

  void _checkLiveMatch() {
    if (_answerController.text.isEmpty) {
      setState(() {
        _liveMatchScore = null;
      });
      return;
    }

    // Get the correct answer (audio transcript)
    final correctAnswer = _extractTranscription(_audioTranscript ?? '');
    if (correctAnswer.isEmpty) {
      return;
    }

    // Calculate similarity locally
    final similarity = _calculateSimilarity(
      _answerController.text.toLowerCase().trim(),
      correctAnswer.toLowerCase().trim(),
    );

    setState(() {
      _liveMatchScore = similarity;
    });
  }

  double _calculateSimilarity(String str1, String str2) {
    // Clean and normalize strings
    final clean1 = str1.replaceAll(RegExp(r'[^\w\s]'), '').trim();
    final clean2 = str2.replaceAll(RegExp(r'[^\w\s]'), '').trim();

    if (clean2.isEmpty) return 0.0;

    // If exact match
    if (clean1 == clean2) return 1.0;

    // Split into words
    final words1 = clean1.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final words2 = clean2.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

    if (words2.isEmpty) return 0.0;

    // Count matching words
    int matches = 0;
    final usedIndices = <int>{};

    for (final word1 in words1) {
      for (int i = 0; i < words2.length; i++) {
        if (!usedIndices.contains(i) && word1 == words2[i]) {
          matches++;
          usedIndices.add(i);
          break;
        }
      }
    }

    // Calculate similarity based on matched words
    final wordSimilarity = matches / words2.length;

    // Also check character-level similarity
    final len1 = clean1.length;
    final len2 = clean2.length;
    if (len2 == 0) return 0.0;

    final minLen = len1 < len2 ? len1 : len2;
    final maxLen = len1 > len2 ? len1 : len2;
    int charMatches = 0;

    for (int i = 0; i < minLen; i++) {
      if (clean1[i] == clean2[i]) {
        charMatches++;
      }
    }

    final charSimilarity = minLen > 0 ? charMatches / maxLen : 0.0;

    // Combine word and character similarity (weighted average)
    return (wordSimilarity * 0.7 + charSimilarity * 0.3);
  }

  Future<void> _loadExercises() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _exercises = await _apiService.getListeningExercises();
      if (_exercises.isNotEmpty) {
        setState(() {
          _currentExercise = _exercises[0];
          _currentExerciseIndex = 0;
        });
        // Load transcript for first exercise
        if (_currentExercise!['audio_url'] != null) {
          await _loadTranscript(_currentExercise!['audio_url']);
        }
      }
    } catch (e) {
      print('Error loading exercises: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading exercises: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadTranscript(String audioUrl) async {
    try {
      _audioTranscript = await _apiService.getAudioTranscript(audioUrl);
      // If user has already typed an answer, check the match again
      if (_answerController.text.isNotEmpty) {
        _checkLiveMatch();
      }
    } catch (e) {
      print('Error loading transcript: $e');
      _audioTranscript = null;
    }
  }

  Future<void> _playAudio() async {
    if (_currentExercise == null) return;

    try {
      final audioUrl = _currentExercise!['audio_url'];
      if (audioUrl == null) return;

      // Construct full URL
      final fullUrl = audioUrl.startsWith('http') 
          ? audioUrl 
          : '${ApiService.baseUrl}$audioUrl';

      await _audioPlayer.play(UrlSource(fullUrl));
      setState(() {
        _isPlaying = true;
      });
    } catch (e) {
      print('Error playing audio: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error playing audio: $e')),
        );
      }
    }
  }

  Future<void> _checkAnswer() async {
    if (_currentExercise == null || _answerController.text.isEmpty) return;

    setState(() {
      _isChecking = true;
      _liveMatchScore = null; // Clear live score when checking
    });

    try {
      final result = await _apiService.checkListeningAnswer(
        _currentExercise!['id'].toString(),
        _answerController.text,
      );
      
      // Add audio transcript if available
      if (_audioTranscript != null && _audioTranscript!.isNotEmpty) {
        result['audio_transcript'] = _audioTranscript;
      }
      
      setState(() {
        _checkResult = result;
        _liveMatchScore = null; // Clear live score when result is shown
      });
    } catch (e) {
      print('Error checking answer: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking answer: $e')),
        );
      }
    } finally {
      setState(() {
        _isChecking = false;
      });
    }
  }

  Widget _buildScoreItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  String _extractTranscription(String text) {
    if (text.isEmpty) return text;
    
    // Extract transcription from JSON-like format
    // Example: {filename: 61-70968-0000.flac, transcription: He began a...}
    // Try to find transcription field and extract its value
    if (text.contains('transcription')) {
      // Pattern 1: {filename: ..., transcription: ...}
      // Match everything after "transcription:" until closing brace
      final pattern1 = RegExp(r'transcription\s*:\s*([^}]+)', dotAll: true);
      final match1 = pattern1.firstMatch(text);
      if (match1 != null) {
        String extracted = match1.group(1)?.trim() ?? '';
        // Remove trailing brace if present
        extracted = extracted.replaceAll(RegExp(r'[}\s]*$'), '').trim();
        if (extracted.isNotEmpty) {
          return extracted;
        }
      }
      
      // Pattern 2: Handle with quotes (use regular string for escaping)
      final pattern2 = RegExp("transcription['\"]?\\s*:\\s*['\"]?([^}]+)", dotAll: true);
      final match2 = pattern2.firstMatch(text);
      if (match2 != null) {
        String extracted = match2.group(1)?.trim() ?? '';
        // Remove trailing brace, quotes, and whitespace
        extracted = extracted.replaceAll(RegExp("[}\"']+\$"), '').trim();
        if (extracted.isNotEmpty) {
          return extracted;
        }
      }
      
      // Pattern 3: If text starts with { and contains transcription, try to extract more aggressively
      if (text.trim().startsWith('{')) {
        // Find the position of "transcription:"
        final transcriptionIndex = text.toLowerCase().indexOf('transcription:');
        if (transcriptionIndex != -1) {
          // Extract from "transcription:" to the end (before closing brace)
          final startIndex = transcriptionIndex + 'transcription:'.length;
          final endIndex = text.lastIndexOf('}');
          if (endIndex > startIndex) {
            String extracted = text.substring(startIndex, endIndex).trim();
            // Remove any trailing characters that might be part of JSON structure
            extracted = extracted.replaceAll(RegExp(r'[,}\s]*$'), '').trim();
            if (extracted.isNotEmpty) {
              return extracted;
            }
          } else {
            // No closing brace found, take everything after transcription:
            String extracted = text.substring(startIndex).trim();
            extracted = extracted.replaceAll(RegExp(r'[,}\s]*$'), '').trim();
            if (extracted.isNotEmpty) {
              return extracted;
            }
          }
        }
      }
    }
    
    // If no transcription found, return original text
    return text;
  }

  Widget _buildAnswerSection(String label, String answer, Color color) {
    // Extract only the transcription if answer contains metadata
    final displayAnswer = _extractTranscription(answer);
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            displayAnswer,
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveScoreWidget() {
    if (_liveMatchScore == null) return const SizedBox.shrink();
    
    final score = _liveMatchScore!;
    final percentage = (score * 100).round();
    
    // Determine color based on score
    Color scoreColor;
    IconData scoreIcon;
    String scoreText;
    
    if (score >= 0.9) {
      scoreColor = Colors.green;
      scoreIcon = Icons.check_circle;
      scoreText = 'Excellent Match!';
    } else if (score >= 0.7) {
      scoreColor = Colors.lightGreen;
      scoreIcon = Icons.check;
      scoreText = 'Good Match';
    } else if (score >= 0.5) {
      scoreColor = Colors.orange;
      scoreIcon = Icons.info;
      scoreText = 'Partial Match';
    } else {
      scoreColor = Colors.red;
      scoreIcon = Icons.close;
      scoreText = 'Keep Trying';
    }
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scoreColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scoreColor.withOpacity(0.5), width: 2),
      ),
      child: Row(
        children: [
          Icon(scoreIcon, color: scoreColor, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scoreText,
                  style: TextStyle(
                    color: scoreColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Match Score: $percentage%',
                  style: TextStyle(
                    color: scoreColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _nextExercise() {
    if (_currentExerciseIndex < _exercises.length - 1) {
      setState(() {
        _currentExerciseIndex++;
        _currentExercise = _exercises[_currentExerciseIndex];
        _answerController.clear();
        _checkResult = null;
        _liveMatchScore = null;
      });
      if (_currentExercise!['audio_url'] != null) {
        _loadTranscript(_currentExercise!['audio_url']);
      }
    }
  }

  void _previousExercise() {
    if (_currentExerciseIndex > 0) {
      setState(() {
        _currentExerciseIndex--;
        _currentExercise = _exercises[_currentExerciseIndex];
        _answerController.clear();
        _checkResult = null;
        _liveMatchScore = null;
      });
      if (_currentExercise!['audio_url'] != null) {
        _loadTranscript(_currentExercise!['audio_url']);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Listening Practice'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _buildPracticeView(),
    );
  }

  Widget _buildPracticeView() {
    if (_currentExercise == null) {
      return const Center(child: Text('No exercises available'));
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
          child: Column(
            children: [
              // Progress indicator
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: _currentExerciseIndex > 0 ? _previousExercise : null,
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (_currentExerciseIndex + 1) / _exercises.length,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward, color: Colors.white),
                      onPressed: _currentExerciseIndex < _exercises.length - 1 ? _nextExercise : null,
                    ),
                  ],
                ),
              ),

              // Exercise info
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(
                      _currentExercise!['title'],
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _currentExercise!['difficulty'],
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Audio player
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Listen to the audio:',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: _isPlaying ? null : _playAudio,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: _isPlaying ? Colors.grey : const Color(0xFF4CAF50),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (_isPlaying ? Colors.grey : const Color(0xFF4CAF50)).withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Icon(
                          _isPlaying ? Icons.pause : Icons.play_arrow,
                          size: 50,
                          color: Colors.white,
                        ),
                      ).animate(target: _isPlaying ? 1 : 0).scale(
                        duration: 200.ms,
                        begin: const Offset(1, 1),
                        end: const Offset(1.1, 1.1),
                      ),
                    ),
                  ],
                ),
              ),

              // Answer input and results
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Type what you heard:',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _answerController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Enter your answer here...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF2196F3), width: 2),
                        ),
                      ),
                    ),
                    // Live match score display
                    if (_liveMatchScore != null && _checkResult == null) ...[
                      const SizedBox(height: 12),
                      _buildLiveScoreWidget(),
                    ],
                    const SizedBox(height: 24),
                    if (_checkResult == null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isChecking ? null : _checkAnswer,
                          child: _isChecking
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text(
                                  'Check Answer',
                                  style: TextStyle(fontSize: 18),
                                ),
                        ),
                      )
                    else
                      _buildResultCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    final result = _checkResult!;
    final isCorrect = result['is_correct'];
    final score = result['score'] ?? 0.0;
    final werScore = result['wer_score'] ?? 0.0;
    final cerScore = result['cer_score'] ?? 0.0;
    final feedback = result['feedback'];
    
    return SingleChildScrollView(
      child: Container(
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
            // Header with result
            Row(
              children: [
                Icon(
                  isCorrect ? Icons.check_circle : Icons.error,
                  color: isCorrect ? Colors.green : Colors.red,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  isCorrect ? 'Correct!' : 'Try Again',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isCorrect ? Colors.green : Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            
            // Score display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isCorrect ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isCorrect ? Colors.green : Colors.orange,
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    'Overall Score: ${(score * 100).round()}%',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isCorrect ? Colors.green : Colors.orange,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildScoreItem('WER', '${(werScore * 100).round()}%', werScore <= 0.2 ? Colors.green : werScore <= 0.4 ? Colors.orange : Colors.red),
                      _buildScoreItem('CER', '${(cerScore * 100).round()}%', cerScore <= 0.1 ? Colors.green : cerScore <= 0.2 ? Colors.orange : Colors.red),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Answers comparison
            _buildAnswerSection('Your answer:', result['user_answer'], Colors.blue),
            const SizedBox(height: 12),
            _buildAnswerSection(
              'Correct answer:',
              (result['audio_transcript'] ?? result['correct_answer']) ?? '',
              Colors.green,
            ),
            const SizedBox(height: 16),
            
            // Feedback
            if (feedback is List)
              ...feedback.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '• $item',
                  style: const TextStyle(fontSize: 14),
                ),
              ))
            else
              Text(
                feedback.toString(),
                style: const TextStyle(fontSize: 14),
              ),
            const SizedBox(height: 20),
            
            // Action buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _answerController.clear();
                        _checkResult = null;
                        _liveMatchScore = null;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                    ),
                    child: const Text('Try Again'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _nextExercise,
                    child: const Text('Next Exercise'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
