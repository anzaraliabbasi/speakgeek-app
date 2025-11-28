import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import '../services/api_service.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ApiService _apiService = ApiService();
  
  List<ChatMessage> _messages = [];
  bool _isRecording = false;
  bool _isSending = false;
  bool _isProcessingVoice = false;

  @override
  void initState() {
    super.initState();
    _initializeRecorder();
    _addWelcomeMessage();
  }

  @override
  void dispose() {
    _recorder.closeRecorder();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initializeRecorder() async {
    await Permission.microphone.request();
    await _recorder.openRecorder();
  }

  void _addWelcomeMessage() {
    _messages.add(ChatMessage(
      text: "Hello! I'm your AI language tutor. I can help you practice conversation, answer questions about grammar, and provide pronunciation tips. How can I help you today?",
      isUser: false,
      timestamp: DateTime.now(),
    ));
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: message,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _messageController.clear();
      _isSending = true;
    });

    _scrollToBottom();

    try {
      // Send message to backend
      final response = await _apiService.sendChatMessage(message);
      
      setState(() {
        _messages.add(ChatMessage(
          text: response['message'],
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isSending = false;
      });
      
      _scrollToBottom();
    } catch (e) {
      // Fallback to mock response if API fails
      await Future.delayed(const Duration(seconds: 2));
      
      final responses = [
        "That's a great question! Let me help you with that.",
        "I understand what you're asking. Here's what I think...",
        "Excellent point! Here's some additional information...",
        "I'm glad you asked that. Let me explain...",
        "That's an interesting topic! Here's my perspective...",
      ];
      
      final randomResponse = responses[DateTime.now().millisecond % responses.length];
      
      setState(() {
        _messages.add(ChatMessage(
          text: randomResponse,
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isSending = false;
      });
      
      _scrollToBottom();
    }
  }

  Future<void> _startVoiceRecording() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final path = '${tempDir.path}/voice_message_${DateTime.now().millisecondsSinceEpoch}.wav';
      
      await _recorder.startRecorder(
        toFile: path,
        codec: Codec.pcm16WAV,
      );
      
      setState(() {
        _isRecording = true;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error starting recording: $e')),
      );
    }
  }

  Future<void> _stopVoiceRecording() async {
    try {
      final path = await _recorder.stopRecorder();
      setState(() {
        _isRecording = false;
      });
      
      if (path != null) {
        await _processVoiceMessage(path);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error stopping recording: $e')),
      );
    }
  }

  Future<void> _processVoiceMessage(String audioPath) async {
    setState(() {
      _isProcessingVoice = true;
    });

    try {
      // Send audio to backend for transcription and AI response
      final response = await _apiService.sendChatMessage('', audioPath: audioPath);
      
      setState(() {
        _messages.add(ChatMessage(
          text: response['transcribed_text'] ?? "Voice message",
          isUser: true,
          timestamp: DateTime.now(),
          isVoiceMessage: true,
        ));
        _isProcessingVoice = false;
      });
      
      _scrollToBottom();
      
      // Add AI response
      setState(() {
        _messages.add(ChatMessage(
          text: response['message'],
          isUser: false,
          timestamp: DateTime.now(),
        ));
      });
      
      _scrollToBottom();
    } catch (e) {
      // Fallback to mock processing if API fails
      await Future.delayed(const Duration(seconds: 2));
      
      final transcribedText = "This is a mock transcription of your voice message.";
      
      setState(() {
        _messages.add(ChatMessage(
          text: transcribedText,
          isUser: true,
          timestamp: DateTime.now(),
          isVoiceMessage: true,
        ));
        _isProcessingVoice = false;
      });
      
      _scrollToBottom();
      
      // Send the transcribed message to AI
      await _sendTranscribedMessage(transcribedText);
    }
  }

  Future<void> _sendTranscribedMessage(String text) async {
    setState(() {
      _isSending = true;
    });

    try {
      // Send transcribed text to backend
      final response = await _apiService.sendChatMessage(text);
      
      setState(() {
        _messages.add(ChatMessage(
          text: response['message'],
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isSending = false;
      });
      
      _scrollToBottom();
    } catch (e) {
      // Fallback to mock response
      await Future.delayed(const Duration(seconds: 1));
      
      setState(() {
        _messages.add(ChatMessage(
          text: "I heard you say: \"$text\". That's a great way to practice! Here's my response...",
          isUser: false,
          timestamp: DateTime.now(),
        ));
        _isSending = false;
      });
      
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Chat Tutor'),
        backgroundColor: const Color(0xFF2196F3),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('AI Chat Tutor'),
                  content: const Text(
                    'This AI tutor can help you practice conversation, answer grammar questions, and provide pronunciation tips. You can type or use voice messages.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            },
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
            stops: [0.0, 0.1, 0.4],
          ),
        ),
        child: Column(
          children: [
            // Messages
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(8),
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
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_isSending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length && _isSending) {
                        return _buildTypingIndicator();
                      }
                      return _buildMessage(_messages[index]);
                    },
                  ),
                ),
              ),
            ),

            // Input area
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  // Voice recording button
                  GestureDetector(
                    onTapDown: (_) => _startVoiceRecording(),
                    onTapUp: (_) => _stopVoiceRecording(),
                    onTapCancel: () => _stopVoiceRecording(),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: _isRecording ? Colors.red : const Color(0xFF4CAF50),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: (_isRecording ? Colors.red : const Color(0xFF4CAF50)).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRecording ? Icons.stop : Icons.mic,
                        color: Colors.white,
                        size: 24,
                      ),
                    ).animate(target: _isRecording ? 1 : 0).scale(
                      duration: 200.ms,
                      begin: const Offset(1, 1),
                      end: const Offset(1.1, 1.1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Text input
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 15,
                          ),
                          suffixIcon: _isProcessingVoice
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                )
                              : IconButton(
                                  icon: const Icon(Icons.send),
                                  onPressed: _sendMessage,
                                ),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessage(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            CircleAvatar(
              backgroundColor: const Color(0xFF2196F3),
              child: const Icon(Icons.smart_toy, color: Colors.white),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: message.isUser 
                    ? const Color(0xFF2196F3) 
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.isVoiceMessage) ...[
                    Row(
                      children: [
                        const Icon(Icons.mic, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Voice message',
                          style: TextStyle(
                            fontSize: 12,
                            color: message.isUser ? Colors.white70 : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                  Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(message.timestamp),
                    style: TextStyle(
                      fontSize: 10,
                      color: message.isUser ? Colors.white70 : Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (message.isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: Colors.grey[300],
              child: const Icon(Icons.person, color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF2196F3),
            child: const Icon(Icons.smart_toy, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _buildTypingDot(0),
                _buildTypingDot(1),
                _buildTypingDot(2),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingDot(int index) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 600 + (index * 200)),
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Colors.grey,
          shape: BoxShape.circle,
        ),
      ).animate(onPlay: (controller) => controller.repeat()).scale(
        duration: 600.ms,
        delay: Duration(milliseconds: index * 200),
        begin: const Offset(1, 1),
        end: const Offset(1.2, 1.2),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    return '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isVoiceMessage;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isVoiceMessage = false,
  });
} 