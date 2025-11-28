import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:io';
import '../services/api_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class SpeakingPracticeScreen extends StatefulWidget {
  const SpeakingPracticeScreen({super.key});

  @override
  State<SpeakingPracticeScreen> createState() => _SpeakingPracticeScreenState();
}

class _SpeakingPracticeScreenState extends State<SpeakingPracticeScreen> {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  final ApiService _apiService = ApiService();
  
  List<Map<String, dynamic>> _topics = [];
  List<String> _sentences = [];
  String? _selectedTopic;
  String? _currentSentence;
  int _currentSentenceIndex = 0;
  
  bool _isRecording = false;
  bool _isAnalyzing = false;
  bool _isLoading = false;
  bool _speechEnabled = false;
  String _transcribedText = '';
  String? _speechLocaleId;
  bool _useWhisperRealtime = false; // enable backend realtime fallback
  bool _snippetLoopActive = false;
  DateTime? _lastPartialTime;
  
  Map<String, dynamic>? _analysisResult;

  @override
  void initState() {
    super.initState();
    _initializeRecorder();
    _initializeSpeechToText();
    _checkWhisperAndLoad();
  }

  Future<void> _startWhisperSnippetLoop() async {
    if (_snippetLoopActive) return;
    _snippetLoopActive = true;
    // Cancel STT if active to avoid mic contention
    try {
      if (_speechToText.isListening) {
        await _speechToText.cancel();
      }
    } catch (_) {}

    while (mounted && _snippetLoopActive && _isRecording) {
      try {
        await Future.delayed(const Duration(milliseconds: 1500));
        String? recordedPath;
        try {
          recordedPath = await _recorder.stopRecorder();
        } catch (_) {
          recordedPath = null;
        }

        if (recordedPath != null) {
          final file = File(recordedPath);
          if (await file.exists()) {
            final text = await _apiService.transcribeSnippet(file);
            if (mounted && text.isNotEmpty) {
              setState(() {
                if (_transcribedText.isEmpty) {
                  _transcribedText = text.trim();
                } else {
                  final current = _transcribedText.trim();
                  if (!current.endsWith(text.trim())) {
                    _transcribedText = (current + ' ' + text).trim();
                  }
                }
              });
            }
          }
        }

        if (!_snippetLoopActive || !_isRecording) break;
        String? tempDir;
        try {
          final dir = await getTemporaryDirectory();
          tempDir = dir.path;
        } catch (e) {
          tempDir = '/tmp';
        }
        final nextPath = '$tempDir/speech_${DateTime.now().millisecondsSinceEpoch}.wav';
        await _recorder.startRecorder(toFile: nextPath, codec: Codec.pcm16WAV);
      } catch (e) {
        print('Whisper snippet loop error: $e');
        await Future.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  Future<void> _checkWhisperAndLoad() async {
    try {
      final available = await _apiService.isWhisperAvailable();
      if (mounted) {
        setState(() {
          _useWhisperRealtime = available;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _useWhisperRealtime = false;
        });
      }
    } finally {
      _loadTopics();
    }
  }

  @override
  void dispose() {
    _recorder.closeRecorder();
    try {
      _speechToText.cancel();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _initializeRecorder() async {
    await Permission.microphone.request();
    await _recorder.openRecorder();
  }

  Future<void> _initializeSpeechToText() async {
    try {
      // Request microphone permission first
      final micPermission = await Permission.microphone.request();
      if (!micPermission.isGranted) {
        print('Microphone permission denied');
        _speechEnabled = false;
        return;
      }

      _speechEnabled = await _speechToText.initialize(
        onError: (error) {
          print('Speech to text error: $error');
          if (mounted) {
            setState(() {
              _transcribedText = 'Error: ${error.errorMsg}';
            });
          }
        },
        onStatus: (status) {
          print('Speech to text status: $status');
          if (mounted) {
            setState(() {
              if (status == 'listening' && _transcribedText.isEmpty) {
                _transcribedText = 'Listening...';
              }
            });
          }
        },
      );
      print('Speech to text initialized: $_speechEnabled');

      // Get exact system locale
      try {
        final sys = await _speechToText.systemLocale();
        _speechLocaleId = sys?.localeId ?? 'en_US';
        print('Using STT locale: $_speechLocaleId');
      } catch (e) {
        _speechLocaleId = 'en_US';
        print('Using fallback locale: $_speechLocaleId');
      }
    } catch (e) {
      print('Error initializing speech to text: $e');
      _speechEnabled = false;
    }
  }


  Future<void> _loadTopics() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load topics from API
      _topics = await _apiService.getTopics();
    } catch (e) {
      // Fallback to mock data if API fails
      _topics = [
        {'id': '1', 'name': 'Greetings', 'description': 'Basic greetings and introductions'},
        {'id': '2', 'name': 'Daily Life', 'description': 'Common daily activities'},
        {'id': '3', 'name': 'Travel', 'description': 'Travel-related conversations'},
        {'id': '4', 'name': 'Food & Dining', 'description': 'Restaurant and food vocabulary'},
        {'id': '5', 'name': 'Shopping', 'description': 'Shopping and commerce'},
        {'id': '6', 'name': 'Weather', 'description': 'Weather and climate'},
      ];
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectTopic(String topicId) async {
    setState(() {
      _selectedTopic = topicId;
      _isLoading = true;
    });

    try {
      // Load sentences from API
      _sentences = await _apiService.getSentencesByTopic(topicId);
      _currentSentenceIndex = 0;
      _currentSentence = _sentences.isNotEmpty ? _sentences[0] : null;
    } catch (e) {
      // Fallback to mock sentences if API fails
      _sentences = [
        'Hello, how are you today?',
        'Nice to meet you.',
        'What is your name?',
        'Where are you from?',
        'How old are you?',
        'What do you do for work?',
        'Do you like this weather?',
        'Have a great day!',
        'See you later!',
        'Take care!',
      ];
      _currentSentenceIndex = 0;
      _currentSentence = _sentences[0];
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _startRecording() async {
    try {
      setState(() {
        _isRecording = true;
        _transcribedText = '';
      });

      // Start speech-to-text
      if (_speechEnabled) {
        try {
          // Cancel any existing session
          if (_speechToText.isListening) {
            await _speechToText.cancel();
          }
          
          // Start listening
          await _speechToText.listen(
            onResult: (result) {
              if (mounted) {
                setState(() {
                  final primary = result.recognizedWords.trim();
                  String text = primary;
                  if (text.isEmpty && result.alternates.isNotEmpty) {
                    text = result.alternates.first.recognizedWords.trim();
                  }
                  _transcribedText = text.isNotEmpty ? text : _transcribedText;
                  _lastPartialTime = DateTime.now();
                  print('Speech recognized: ${result.recognizedWords}');
                });
              }
            },
            listenFor: const Duration(seconds: 120),
            pauseFor: const Duration(seconds: 10),
            partialResults: true,
            localeId: _speechLocaleId ?? 'en_US',
            listenMode: stt.ListenMode.dictation,
            cancelOnError: false,
          );
          print('✅ Speech to text started successfully');
          // If no partial after a short time, fallback to whisper loop
          Future.delayed(const Duration(seconds: 3), () {
            if (!mounted) return;
            if (_isRecording && _useWhisperRealtime && (_transcribedText.isEmpty)) {
              _startWhisperSnippetLoop();
            }
          });
        } catch (e) {
          print('❌ Speech to text error: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Speech recognition error: $e')),
            );
          }
        }
      } else {
        print('⚠️ Speech to text not enabled - trying to reinitialize');
        await _initializeSpeechToText();
        if (_speechEnabled) {
          try {
            await _speechToText.listen(
              onResult: (result) {
                if (mounted) {
                  setState(() {
                    final primary = result.recognizedWords.trim();
                    String text = primary;
                    if (text.isEmpty && result.alternates.isNotEmpty) {
                      text = result.alternates.first.recognizedWords.trim();
                    }
                    _transcribedText = text.isNotEmpty ? text : _transcribedText;
                    _lastPartialTime = DateTime.now();
                  });
                }
              },
              listenFor: const Duration(seconds: 120),
              pauseFor: const Duration(seconds: 10),
              partialResults: true,
              localeId: _speechLocaleId ?? 'en_US',
              listenMode: stt.ListenMode.dictation,
              cancelOnError: false,
            );
            print('✅ Speech to text started after reinit');
            Future.delayed(const Duration(seconds: 3), () {
              if (!mounted) return;
              if (_isRecording && _useWhisperRealtime && (_transcribedText.isEmpty)) {
                _startWhisperSnippetLoop();
              }
            });
          } catch (e) {
            print('❌ Late STT start failed: $e');
          }
        } else {
          print('⚠️ Speech to text still not enabled after reinit');
        }
      }

      // If STT didn't start and whisper is available, start loop recorder now
      if (!_speechEnabled && _useWhisperRealtime) {
        try {
          String? tempDir;
          try {
            final dir = await getTemporaryDirectory();
            tempDir = dir.path;
          } catch (e) {
            tempDir = '/tmp';
          }

          final path = '$tempDir/speech_${DateTime.now().millisecondsSinceEpoch}.wav';
          await _recorder.startRecorder(toFile: path, codec: Codec.pcm16WAV);
          print('✅ Audio recording started');
          _startWhisperSnippetLoop();
        } catch (e) {
          print('⚠️ Audio recording failed (whisper loop): $e');
        }
      }
      
    } catch (e) {
      print('❌ Error starting recording: $e');
      setState(() {
        _isRecording = false;
      });
    }
  }

  Future<void> _stopRecording() async {
    try {
      setState(() {
        _isRecording = false;
      });

      // Stop speech-to-text
      try {
        if (_speechToText.isListening) {
          await _speechToText.stop();
        }
      } catch (e) {
        print('Error stopping speech to text: $e');
      }

      // Stop whisper loop and recorder
      _snippetLoopActive = false;

      // Try to stop audio recorder and analyze
      String? recordedPath;
      try {
        recordedPath = await _recorder.stopRecorder();
        print('Recording stopped, file: $recordedPath');
      } catch (e) {
        print('Error stopping audio recorder: $e');
      }

      // Analyze what the user said against the target sentence
      if (_transcribedText.isNotEmpty) {
        await _analyzeSpeechText(_transcribedText);
      } else if (recordedPath != null) {
        await _analyzeSpeech(recordedPath);
      } else {
        // Show error if no speech was captured
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No speech detected. Please try again.')),
          );
        }
      }
    } catch (e) {
      print('Error stopping recording: $e');
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isAnalyzing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error stopping recording: $e')),
        );
      }
    }
  }

  Future<void> _analyzeSpeechText(String speechText) async {
    if (_currentSentence == null) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Calculate similarity locally first
      final similarity = _calculateSimilarity(speechText.toLowerCase(), _currentSentence!.toLowerCase());
      final wer = _calculateWER(_currentSentence!, speechText);
      final cer = _calculateCER(_currentSentence!, speechText);
      
      // Determine if it matches
      final isCorrect = similarity >= 0.8;
      final pronunciationScore = similarity;

      // Generate feedback
      List<String> tips = [];
      if (!isCorrect) {
        tips.add('Your answer doesn\'t match. Try again!');
        tips.add('Expected: $_currentSentence');
        tips.add('You said: $speechText');
      } else {
        tips.add('Excellent! You got it right!');
      }
      
      if (wer > 0.3) {
        tips.add('Try to match more words accurately');
      }
      if (cer > 0.2) {
        tips.add('Pay attention to individual sounds');
      }

      setState(() {
        _analysisResult = {
          'transcribed_text': speechText,
          'wer_score': wer,
          'cer_score': cer,
          'pronunciation_score': pronunciationScore,
          'accent_classification': 'unknown',
          'accent_confidence': 0.0,
          'is_completely_incorrect': !isCorrect,
          'tips': tips,
          'analysis_complete': true
        };
        _isAnalyzing = false;
      });

      // Also try to send to backend for ML analysis if possible
      // (but don't block on it)
    } catch (e) {
      print('Error analyzing speech text: $e');
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  double _calculateSimilarity(String str1, String str2) {
    final words1 = str1.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    final words2 = str2.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    
    if (words2.isEmpty) return 0.0;
    
    int matches = 0;
    for (final word in words1) {
      if (words2.contains(word)) {
        matches++;
      }
    }
    
    return matches / words2.length;
  }

  double _calculateWER(String reference, String hypothesis) {
    final refWords = reference.toLowerCase().split(' ');
    final hypWords = hypothesis.toLowerCase().split(' ');
    
    if (refWords.isEmpty) return 1.0;
    
    // Simple edit distance calculation
    final distance = _editDistance(refWords, hypWords);
    return distance / refWords.length;
  }

  double _calculateCER(String reference, String hypothesis) {
    final refChars = reference.toLowerCase().replaceAll(' ', '').split('');
    final hypChars = hypothesis.toLowerCase().replaceAll(' ', '').split('');
    
    if (refChars.isEmpty) return 1.0;
    
    final distance = _editDistance(refChars, hypChars);
    return distance / refChars.length;
  }

  int _editDistance(List<String> s1, List<String> s2) {
    final n = s1.length;
    final m = s2.length;
    
    if (n == 0) return m;
    if (m == 0) return n;
    
    final dp = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
    
    for (var i = 0; i <= n; i++) {
      for (var j = 0; j <= m; j++) {
        if (i == 0) {
          dp[i][j] = j;
        } else if (j == 0) {
          dp[i][j] = i;
        } else if (s1[i - 1] == s2[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1];
        } else {
          final candidates = [dp[i - 1][j], dp[i][j - 1], dp[i - 1][j - 1]];
          dp[i][j] = 1 + candidates.reduce((a, b) => a < b ? a : b);
        }
      }
    }
    
    return dp[n][m];
  }

  Future<void> _analyzeSpeech(String audioPath) async {
    if (_currentSentence == null) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      // Send audio to backend for analysis
      final audioFile = File(audioPath);
      final result = await _apiService.analyzeSpeech(audioFile, _currentSentence!);
      
      setState(() {
        _analysisResult = result;
        _isAnalyzing = false;
      });
    } catch (e) {
      print('Error analyzing speech: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error analyzing speech: $e')),
        );
      }
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  void _nextSentence() {
    if (_currentSentenceIndex < _sentences.length - 1) {
      setState(() {
        _currentSentenceIndex++;
        _currentSentence = _sentences[_currentSentenceIndex];
        _analysisResult = null;
      });
    }
  }

  void _previousSentence() {
    if (_currentSentenceIndex > 0) {
      setState(() {
        _currentSentenceIndex--;
        _currentSentence = _sentences[_currentSentenceIndex];
        _analysisResult = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Speaking Practice'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: _selectedTopic == null ? _buildTopicSelection() : _buildPracticeView(),
    );
  }

  Widget _buildTopicSelection() {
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
          stops: [0.0, 0.3, 0.8],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              child: const Column(
                children: [
                  Icon(
                    Icons.mic,
                    size: 60,
                    color: Colors.white,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Choose a Topic',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Select a topic to practice speaking',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Container(
                      padding: const EdgeInsets.all(16),
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 1.2,
                        ),
                        itemCount: _topics.length,
                        itemBuilder: (context, index) {
                          final topic = _topics[index];
                          return GestureDetector(
                            onTap: () => _selectTopic(topic['id']),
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
                                  Icon(
                                    Icons.topic,
                                    size: 40,
                                    color: const Color(0xFF2196F3),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    topic['name'],
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    topic['description'],
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPracticeView() {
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
                      onPressed: _currentSentenceIndex > 0 ? _previousSentence : null,
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: _sentences.isNotEmpty ? (_currentSentenceIndex + 1) / _sentences.length : 0.0,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward, color: Colors.white),
                      onPressed: _currentSentenceIndex < _sentences.length - 1 ? _nextSentence : null,
                    ),
                  ],
                ),
              ),

              // Current sentence
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Text(
                      'Say this sentence:',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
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
                      child: Text(
                        _currentSentence ?? '',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Speech-to-text transcript field
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blueAccent, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Speech-to-Text:',
                                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blueGrey),
                              ),
                              const Spacer(),
                              Text(
                                'STT: ${_speechEnabled ? "ON" : "OFF"}',
                                style: TextStyle(
                                  fontSize: 12, 
                                  color: _speechEnabled ? Colors.green : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _transcribedText.isNotEmpty || _isRecording
                              ? (_transcribedText.isNotEmpty ? _transcribedText : 'Listening...')
                              : 'Your speech will appear here.',
                            style: const TextStyle(fontSize: 16, color: Colors.black87),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Recording controls and results
              Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_isAnalyzing)
                      const Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text(
                            'Analyzing your speech...',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    else if (_analysisResult != null)
                      _buildAnalysisResult()
                    else
                      _buildRecordingControls(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecordingControls() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: _isRecording ? _stopRecording : _startRecording,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: _isRecording ? Colors.red : const Color(0xFF4CAF50),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (_isRecording ? Colors.red : const Color(0xFF4CAF50)).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              _isRecording ? Icons.stop : Icons.mic,
              size: 60,
              color: Colors.white,
            ),
          ).animate(target: _isRecording ? 1 : 0).scale(
            duration: 200.ms,
            begin: const Offset(1, 1),
            end: const Offset(1.1, 1.1),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _isRecording ? 'Tap to stop recording' : 'Tap to start recording',
          style: const TextStyle(
            fontSize: 18,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (_isRecording) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Column(
              children: [
                const Text(
                  'You said:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _transcribedText.isNotEmpty ? _transcribedText : 'Listening...',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAnalysisResult() {
    final result = _analysisResult!;
    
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
            const Text(
              'Analysis Results',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Transcribed text
            if (result['transcribed_text'] != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'What you said:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result['transcribed_text'],
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Pronunciation feedback
            if (result['is_completely_incorrect'] == true) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your pronunciation is incorrect.',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            
            // Scores
            _buildScoreRow('Pronunciation Score', result['pronunciation_score']),
            _buildScoreRow('Word Error Rate (WER)', result['wer_score'], isErrorRate: true),
            _buildScoreRow('Character Error Rate (CER)', result['cer_score'], isErrorRate: true),
            
            // Accent classification
            if (result['accent_classification'] != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.record_voice_over, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Accent Classification: ${result['accent_classification'].toString().toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          if (result['accent_confidence'] != null)
                            Text(
                              'Confidence: ${(result['accent_confidence'] * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.blue,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 16),
            const Text(
              'Tips for improvement:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...(result['tips'] as List<String>).map((tip) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(fontSize: 16)),
                  Expanded(child: Text(tip)),
                ],
              ),
            )),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _nextSentence,
                child: const Text('Next Sentence'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreRow(String label, double score, {bool isErrorRate = false}) {
    final percentage = (score * 100).round();
    Color color;
    
    if (isErrorRate) {
      // For error rates, lower is better
      color = score <= 0.2 ? Colors.green : score <= 0.4 ? Colors.orange : Colors.red;
    } else {
      // For scores, higher is better
      color = score >= 0.8 ? Colors.green : score >= 0.6 ? Colors.orange : Colors.red;
    }
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            '$percentage%',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
} 


