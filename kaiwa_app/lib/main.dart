import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:js' as js;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'kAIwa Language Tutor',
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: const Scaffold(
        backgroundColor: Colors.transparent,
        body: kAIwaInterface(),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final bool hasVocab;
  final bool isTranscribed;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.hasVocab,
    required this.isTranscribed,
  });
}

class kAIwaInterface extends StatefulWidget {
  const kAIwaInterface({super.key});

  @override
  State<kAIwaInterface> createState() => _kAIwaInterfaceState();
}

class _kAIwaInterfaceState extends State<kAIwaInterface> {
  bool _isRecording = false;
  bool _isSpacePressed = false;
  List<ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    // Add initial conversation with vocabulary example
    _messages.addAll([
      ChatMessage(
        text: "こんにちは！今日は何について話しましょうか？",
        isUser: false,
        hasVocab: false,
        isTranscribed: false,
      ),
    ]);
    
    // Set up JavaScript callback for transcription
    js.context['onTranscriptionComplete'] = (String transcribedText) {
      setState(() {
        _messages.add(ChatMessage(
          text: transcribedText,
          isUser: true,
          hasVocab: false,
          isTranscribed: true,
        ));
      });
    };
  }

  void _startRecording() {
    js.context.callMethod('startRecording');
  }

  void _stopRecording() {
    js.context.callMethod('stopRecording');
  }

  void _toggleRecording() {
    if (_isRecording) {
      _stopRecording();
      setState(() {
        _isRecording = false;
      });
    } else {
      _startRecording();
      setState(() {
        _isRecording = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return RawKeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      onKey: (RawKeyEvent event) {
        if (event.logicalKey == LogicalKeyboardKey.space) {
          if (event is RawKeyDownEvent && !_isSpacePressed) {
            setState(() {
              _isSpacePressed = true;
              _isRecording = true;
            });
            _startRecording();
          } else if (event is RawKeyUpEvent && _isSpacePressed) {
            setState(() {
              _isSpacePressed = false;
              _isRecording = false;
            });
            _stopRecording();
          }
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              Color(0xFFFF6347), // Tomato/coral
              Color(0xFFFF7F7F), // Light coral
              Color(0xFFDA70D6), // Orchid
              Color(0xFF9370DB), // Medium slate blue
            ],
            stops: [0.0, 0.35, 0.65, 1.0],
          ),
        ),
        child: Row(
          children: [
            // Left Sidebar
            Container(
              width: 250,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.1),
                border: Border(
                  right: BorderSide(
                    color: Colors.white.withOpacity(0.2),
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                children: [
                  // Header with logo
                  Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Center(
                            child: Text(
                              '会話',
                              style: TextStyle(
                                color: Color(0xFFFF6347),
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'kAIwa',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Navigation Items
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        // Chat item
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.chat_bubble_outline,
                                color: Colors.white,
                                size: 18,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Chat',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Practice item
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.school_outlined,
                                color: Colors.white70,
                                size: 18,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Practice',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Vocabulary item
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.book_outlined,
                                color: Colors.white70,
                                size: 18,
                              ),
                              SizedBox(width: 12),
                              Text(
                                'Vocabulary',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Main Content Area
            Expanded(
              child: Column(
                children: [
                  // Chat Area
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          // Messages list
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return ListView.builder(
                                  itemCount: _messages.length,
                                  itemBuilder: (context, index) {
                                    final message = _messages[index];
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 16),
                                      child: message.hasVocab
                                          ? _buildChatBubbleWithVocab(
                                              message.text, 
                                              message.isUser,
                                              isTranscribed: message.isTranscribed,
                                              maxWidth: constraints.maxWidth * 0.5,
                                            )
                                          : _buildChatBubble(
                                              message.text, 
                                              message.isUser,
                                              isTranscribed: message.isTranscribed,
                                              maxWidth: constraints.maxWidth * 0.5,
                                            ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          
                          const SizedBox(height: 20),
                          
                          // Input Area
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Type a message or hold spacebar to speak...',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                GestureDetector(
                                  onTap: _toggleRecording,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: _isRecording ? const Color(0xFF4CAF50) : const Color(0xFF4A90E2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          _isRecording ? Icons.stop : Icons.mic,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          _isRecording ? 'Stop' : 'Speak',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF8C42),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Icon(
                                    Icons.arrow_forward,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          const SizedBox(height: 20),
                        ],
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

  Widget _buildChatBubble(String text, bool isUser, {bool isTranscribed = false, double maxWidth = 400}) {
    return Row(
      mainAxisAlignment: (isUser || isTranscribed) ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isUser && !isTranscribed) ...[
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: const Icon(
              Icons.refresh,
              color: Colors.white70,
              size: 16,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: const Icon(
              Icons.star_border,
              color: Colors.white70,
              size: 16,
            ),
          ),
        ],
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isTranscribed 
                  ? const Color(0xFFFF8C42) // Pleasing orange color
                  : isUser 
                      ? const Color(0xFFFF8C42)
                      : Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isTranscribed)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.mic,
                          size: 16,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Transcribed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    color: (isUser || isTranscribed) ? Colors.white : Colors.black87,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isUser && !isTranscribed)
          Container(
            margin: const EdgeInsets.only(left: 8),
            child: Icon(
              Icons.close,
              color: Colors.white.withOpacity(0.7),
              size: 16,
            ),
          ),
      ],
    );
  }

  Widget _buildChatBubbleWithVocab(String text, bool isUser, {bool isTranscribed = false, double maxWidth = 400}) {
    return Row(
      mainAxisAlignment: (isUser || isTranscribed) ? MainAxisAlignment.end : MainAxisAlignment.start,
      children: [
        if (!isUser && !isTranscribed) ...[
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: const Icon(
              Icons.refresh,
              color: Colors.white70,
              size: 16,
            ),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: const Icon(
              Icons.star_border,
              color: Colors.white70,
              size: 16,
            ),
          ),
        ],
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isTranscribed 
                  ? const Color(0xFFFF8C42) // Pleasing orange color
                  : isUser 
                      ? const Color(0xFFFF8C42)
                      : Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isTranscribed)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.mic,
                          size: 16,
                          color: Colors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Transcribed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    color: (isUser || isTranscribed) ? Colors.white : Colors.black87,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Text(
                            '予定',
                            style: TextStyle(
                              color: Color(0xFF4A90E2),
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'よてい',
                            style: TextStyle(
                              color: Color(0xFF4A90E2),
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          Spacer(),
                          Text(
                            'JLPT',
                            style: TextStyle(
                              color: Color(0xFF4A90E2),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'noun (common) (futsuumeishi) & noun or participle which takes the aux. verb suru',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'plans, arrangement, schedule, program, programme, expectation, estimate',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!isUser && !isTranscribed)
          Container(
            margin: const EdgeInsets.only(left: 8),
            child: Icon(
              Icons.close,
              color: Colors.white.withOpacity(0.7),
              size: 16,
            ),
          ),
      ],
    );
  }
}