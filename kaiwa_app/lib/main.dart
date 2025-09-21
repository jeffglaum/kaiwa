import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:js' as js;
import 'dart:js_util' as js_util;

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
  
  // Voice management - Japanese only
  List<Map<String, dynamic>> _japaneseVoices = [];
  String? _selectedTeacherVoice;  // Japanese female voice
  String? _selectedStudentVoice;  // Japanese male voice
  bool _voicesLoaded = false;
  
  // LLM integration
  bool _isWaitingForTeacherResponse = false;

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
    
    // Automatically speak the initial teacher message after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      _speakTeacherMessage("こんにちは！今日は何について話しましょうか？");
    });
    
    // Load voices after a delay to ensure JavaScript is ready
    Future.delayed(const Duration(milliseconds: 1500), () {
      _loadVoices();
    });
    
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
      
      // Get teacher response after a short delay
      Future.delayed(const Duration(milliseconds: 1000), () {
        _getTeacherResponse(transcribedText);
      });
    };
    
    // Set up callback for when recording playback ends (to trigger TTS)
    js.context['onRecordingPlaybackEnd'] = js.allowInterop((String transcribedText) {
      // Speak transcribed text with male voice after recording ends
      _speakTranscribedText(transcribedText);
    });
  }
  
  @override
  void dispose() {
    super.dispose();
  }

  void _startRecording() {
    js.context.callMethod('startRecording');
  }

  void _stopRecording() {
    js.context.callMethod('stopRecording');
  }

  void _speakTeacherMessage(String text) {
    print('Flutter: Calling speakTeacherMessage with: $text');
    js.context.callMethod('speakTeacherMessage', [text]);
  }

  void _speakTranscribedText(String text) {
    print('Flutter: Calling speakTranscribedText with: $text');
    js.context.callMethod('speakTranscribedText', [text]);
  }

  void _stopSpeaking() {
    js.context.callMethod('stopSpeaking');
  }
  
  // Voice management methods
  Future<void> _loadVoices() async {
    try {
      // Wait a bit for voices to be initialized
      await Future.delayed(const Duration(milliseconds: 1000));
      
      final japaneseVoicesJs = js.context.callMethod('getAvailableJapaneseVoices');
      
      if (japaneseVoicesJs != null) {
        setState(() {
          _japaneseVoices = List<Map<String, dynamic>>.from(
            (japaneseVoicesJs as List).map((voice) => {
              'name': voice['name'],
              'lang': voice['lang'],
              'gender': voice['gender'],
              'isSelectedTeacher': voice['isSelectedTeacher'],
              'isSelectedStudent': voice['isSelectedStudent'],
            })
          );
          
          // Set initial selections
          final selectedTeacher = _japaneseVoices.firstWhere(
            (voice) => voice['isSelectedTeacher'] == true,
            orElse: () => _japaneseVoices.isNotEmpty ? _japaneseVoices.first : {},
          );
          final selectedStudent = _japaneseVoices.firstWhere(
            (voice) => voice['isSelectedStudent'] == true,
            orElse: () => _japaneseVoices.length > 1 ? _japaneseVoices[1] : (_japaneseVoices.isNotEmpty ? _japaneseVoices.first : {}),
          );
          
          _selectedTeacherVoice = selectedTeacher['name'];
          _selectedStudentVoice = selectedStudent['name'];
          _voicesLoaded = true;
        });
      }
    } catch (e) {
      print('Error loading voices: $e');
    }
  }
  
  void _setTeacherVoice(String? voiceName) {
    if (voiceName != null) {
      final success = js.context.callMethod('setJapaneseTeacherVoice', [voiceName]);
      if (success) {
        setState(() {
          _selectedTeacherVoice = voiceName;
        });
      }
    }
  }
  
  void _setStudentVoice(String? voiceName) {
    if (voiceName != null) {
      final success = js.context.callMethod('setJapaneseStudentVoice', [voiceName]);
      if (success) {
        setState(() {
          _selectedStudentVoice = voiceName;
        });
      }
    }
  }
  
  // LLM integration methods
  Future<void> _getTeacherResponse(String studentMessage) async {
    print('Flutter: Getting teacher response for: $studentMessage');
    
    setState(() {
      _isWaitingForTeacherResponse = true;
    });
    
    try {
      // Check if LLM service is available
      final llmServiceAvailable = js.context['getLLMResponse'] != null;
      print('Flutter: LLM service available: $llmServiceAvailable');
      
      if (!llmServiceAvailable) {
        print('Flutter: LLM service not available, using fallback');
        _addTeacherMessage('そうですね！続けてください。');
        return;
      }
      
      // Get response from LLM service
      print('Flutter: Calling getLLMResponse...');
      final responsePromise = js.context.callMethod('getLLMResponse', [studentMessage]);
      print('Flutter: Promise created: $responsePromise');
      print('Flutter: Promise type: ${responsePromise.runtimeType}');
      
      // Convert JS Promise to Dart Future
      final response = await js_util.promiseToFuture(responsePromise);
      print('Flutter: Received response: $response');
      print('Flutter: Response type: ${response.runtimeType}');
      
      if (response != null && response.toString().isNotEmpty) {
        print('Flutter: Adding teacher message: ${response.toString()}');
        _addTeacherMessage(response.toString());
      } else {
        print('Flutter: Empty response, using fallback');
        _addTeacherMessage('すみません、もう一度お願いします。');
      }
    } catch (e) {
      print('Flutter: Error getting teacher response: $e');
      print('Flutter: Error type: ${e.runtimeType}');
      _addTeacherMessage('申し訳ありませんが、今は応答できません。');
    } finally {
      setState(() {
        _isWaitingForTeacherResponse = false;
      });
    }
  }
  
  void _addTeacherMessage(String text) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: false,
        hasVocab: false,
        isTranscribed: false,
      ));
    });
    
    // Automatically speak teacher message after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      _speakTeacherMessage(text);
    });
  }

  // Helper method to add teacher messages with automatic TTS (for future use)
  // void _addTeacherMessage(String text, {bool hasVocab = false}) {
  //   setState(() {
  //     _messages.add(ChatMessage(
  //       text: text,
  //       isUser: false,
  //       hasVocab: hasVocab,
  //       isTranscribed: false,
  //     ));
  //   });
  //   
  //   // Automatically speak teacher message after a short delay
  //   Future.delayed(const Duration(milliseconds: 300), () {
  //     _speakTeacherMessage(text);
  //   });
  // }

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
                        
                        // Divider
                        Container(
                          margin: const EdgeInsets.symmetric(vertical: 16),
                          height: 1,
                          color: Colors.white.withOpacity(0.2),
                        ),
                        
                        // Voice Settings Section
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.settings_voice,
                                color: Colors.white70,
                                size: 16,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Voice Settings',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Teacher Voice Selection (Japanese Female)
                        if (_voicesLoaded && _japaneseVoices.isNotEmpty) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Teacher Voice (先生)',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedTeacherVoice,
                                      isExpanded: true,
                                      iconEnabledColor: Colors.white70,
                                      dropdownColor: const Color(0xFF2A2A3A),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                      items: _japaneseVoices.map((voice) {
                                        return DropdownMenuItem<String>(
                                          value: voice['name'],
                                          child: Text(
                                            '${voice['name']} (${voice['gender'] ?? 'unknown'})',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: _setTeacherVoice,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        
                        // Student Voice Selection (Japanese Male)
                        if (_voicesLoaded && _japaneseVoices.isNotEmpty) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Student Voice (学生)',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 1,
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedStudentVoice,
                                      isExpanded: true,
                                      iconEnabledColor: Colors.white70,
                                      dropdownColor: const Color(0xFF2A2A3A),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                      items: _japaneseVoices.map((voice) {
                                        return DropdownMenuItem<String>(
                                          value: voice['name'],
                                          child: Text(
                                            '${voice['name']} (${voice['gender'] ?? 'unknown'})',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: _setStudentVoice,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        
                        // Voice test buttons
                        if (_voicesLoaded) ...[
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(right: 4),
                                  child: ElevatedButton(
                                    onPressed: () => _speakTeacherMessage('こんにちは、私は先生です'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white.withOpacity(0.1),
                                      foregroundColor: Colors.white70,
                                      padding: const EdgeInsets.symmetric(vertical: 6),
                                      minimumSize: const Size(0, 28),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    child: const Text(
                                      'Test 先生',
                                      style: TextStyle(fontSize: 10),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(left: 4),
                                  child: ElevatedButton(
                                    onPressed: () => _speakTranscribedText('はい、私は学生です'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white.withOpacity(0.1),
                                      foregroundColor: Colors.white70,
                                      padding: const EdgeInsets.symmetric(vertical: 6),
                                      minimumSize: const Size(0, 28),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    child: const Text(
                                      'Test 学生',
                                      style: TextStyle(fontSize: 10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        
                        // Loading indicator
                        if (!_voicesLoaded) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: const Row(
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white60),
                                  ),
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Loading voices...',
                                  style: TextStyle(
                                    color: Colors.white60,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
                                // Stop TTS button
                                GestureDetector(
                                  onTap: _stopSpeaking,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: Colors.red.withOpacity(0.5),
                                        width: 1,
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.stop,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Stop TTS',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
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
                      : const Color(0xFFE8E8E8), // Slightly darker gray for teacher messages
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
                const SizedBox(height: 8),
                // TTS Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (isTranscribed) {
                          _speakTranscribedText(text);
                        } else if (!isUser) {
                          _speakTeacherMessage(text);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.volume_up,
                          size: 16,
                          color: (isUser || isTranscribed) ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ),
                  ],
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
                      : const Color(0xFFE8E8E8), // Slightly darker gray for teacher messages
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
                const SizedBox(height: 8),
                // TTS Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (isTranscribed) {
                          _speakTranscribedText(text);
                        } else if (!isUser) {
                          _speakTeacherMessage(text);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.volume_up,
                          size: 16,
                          color: (isUser || isTranscribed) ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ),
                  ],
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