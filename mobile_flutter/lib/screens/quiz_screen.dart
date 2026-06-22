import 'package:flutter/material.dart';

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class QuizScreen extends StatefulWidget {
  final String videoId;

  const QuizScreen({Key? key, required this.videoId}) : super(key: key);

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentQuestionIndex = 0;
  String? _selectedOptionId;
  bool _isAnswerChecked = false;
  Map<String, dynamic>? _quizData;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _fetchQuiz();
  }

  Future<void> _fetchQuiz() async {
    try {
      final storage = const FlutterSecureStorage();
      String? token = await storage.read(key: 'jwt_token');
      final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
      final response = await http.get(
        Uri.parse('$baseUrl/quiz/video/${widget.videoId}'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        setState(() {
          _quizData = jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() {
          _hasError = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  void _checkAnswer() {
    if (_selectedOptionId == null) return;
    setState(() {
      _isAnswerChecked = true;
    });
  }

  Future<void> _nextQuestion() async {
    if (_currentQuestionIndex < (_quizData!['questions'] as List).length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _selectedOptionId = null;
        _isAnswerChecked = false;
      });
    } else {
      // Submit attempt
      try {
        final storage = const FlutterSecureStorage();
        String? token = await storage.read(key: 'jwt_token');
        final String baseUrl = kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';
        await http.post(
          Uri.parse('$baseUrl/quiz/${_quizData!['id']}/attempt'),
          headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
          body: jsonEncode({'score': 1}), // In real app calculate score based on answers
        );
      } catch (e) {}
      
      // Quiz Complete
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Quiz completed successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(backgroundColor: const Color(0xFF0A0A0A), body: Center(child: CircularProgressIndicator(color: const Color(0xFFE2F835))));
    }

    if (_hasError || _quizData == null || (_quizData!['questions'] as List).isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: Center(child: Text('No quiz available for this video.', style: TextStyle(color: Colors.white70))),
      );
    }

    final question = _quizData!['questions'][_currentQuestionIndex];
    final options = question['options'] as List;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _quizData!['title'],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Progress Bar
              Container(
                height: 4,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: (_currentQuestionIndex + 1) / (_quizData!['questions'] as List).length,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2F835),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              Text(
                'Question ${_currentQuestionIndex + 1} of ${(_quizData!['questions'] as List).length}',
                style: const TextStyle(
                  color: Color(0xFFE2F835),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              
              Text(
                question['text'],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 40),
              
              Expanded(
                child: ListView.separated(
                  itemCount: options.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final isSelected = _selectedOptionId == option['id'];
                    final isCorrect = option['isCorrect'];

                    Color borderColor = Colors.white.withOpacity(0.1);
                    Color bgColor = const Color(0xFF161616);
                    Color textColor = Colors.white;

                    if (_isAnswerChecked) {
                      if (isSelected && isCorrect) {
                        borderColor = Colors.greenAccent;
                        bgColor = Colors.greenAccent.withOpacity(0.1);
                      } else if (isSelected && !isCorrect) {
                        borderColor = Colors.redAccent;
                        bgColor = Colors.redAccent.withOpacity(0.1);
                      } else if (isCorrect) {
                        borderColor = Colors.greenAccent.withOpacity(0.5);
                      }
                    } else if (isSelected) {
                      borderColor = const Color(0xFFE2F835);
                      bgColor = const Color(0xFFE2F835).withOpacity(0.05);
                    }

                    return GestureDetector(
                      onTap: () {
                        if (!_isAnswerChecked) {
                          setState(() {
                            _selectedOptionId = option['id'];
                          });
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderColor, width: 2),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected 
                                    ? (_isAnswerChecked ? (isCorrect ? Colors.greenAccent : Colors.redAccent) : const Color(0xFFE2F835)) 
                                    : Colors.white.withOpacity(0.3),
                                  width: 2,
                                ),
                                color: isSelected 
                                    ? (_isAnswerChecked ? (isCorrect ? Colors.greenAccent : Colors.redAccent) : const Color(0xFFE2F835)) 
                                    : Colors.transparent,
                              ),
                              child: isSelected
                                ? Icon(
                                    _isAnswerChecked ? (isCorrect ? Icons.check : Icons.close) : Icons.check,
                                    size: 16,
                                    color: const Color(0xFF111111),
                                  )
                                : null,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                option['text'],
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 16,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),
              
              ElevatedButton(
                onPressed: _selectedOptionId == null 
                  ? null 
                  : (_isAnswerChecked ? _nextQuestion : _checkAnswer),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE2F835),
                  disabledBackgroundColor: Colors.white.withOpacity(0.1),
                  foregroundColor: const Color(0xFF111111),
                  disabledForegroundColor: Colors.white.withOpacity(0.3),
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _isAnswerChecked ? 'Continue' : 'Check Answer',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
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
