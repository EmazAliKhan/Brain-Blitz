// lib/screens/gamePlay.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'resultScreen.dart';
import 'winnerScreen.dart';
import 'game_config.dart';
import '../services/network_service.dart';
import '../utilis/question_loader.dart';

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key});

  @override
  State<GameplayScreen> createState() {
    print("🎮 GameplayScreen CREATE STATE CALLED");
    return _GameplayScreenState();
  }
}

class _GameplayScreenState extends State<GameplayScreen> {
  int _timeLeft = GameConfig.QUESTION_TIME;
  Timer? _timer;

  int? _selectedAnswerIndex;
  bool _isAnswered = false;
  bool _isLocked = false;
  bool _isTimeUp = false;

  String _question = "";
  String _hint = "";
  List<String> _answers = [];
  int _correctAnswerIndex = 0;
  String _correctAnswerText = "";
  int _currentRound = 1;
  bool _isLoading = true;

  // For local JSON questions
  List<Map<String, dynamic>> _allQuestions = [];
  int _currentQuestionIndex = 0;
  int _totalQuestions = 0;

  // ================= INIT =================
  @override
  void initState() {
    super.initState();

    print("🚀 GAMEPLAY INIT");

    // Single player always uses local JSON
    if (GameConfig.isSinglePlayer()) {
      print("🎮 Single player mode - loading questions from JSON");
      _loadAllQuestions();
    }
    // Multiplayer with backend
    else if (GameConfig.shouldUseBackend()) {
      print("🌐 Using backend");
      NetworkService.addListener(_handleServerMessage);
      _isLoading = true;
      print("⏳ Waiting for question...");
    }
    // Local multiplayer testing
    else {
      print("📦 Local multiplayer testing mode");
      _loadAllQuestions(); // Also use JSON for local multiplayer testing
    }
  }

  // ================= LOAD FROM JSON FILE =================
  Future<void> _loadAllQuestions() async {
    _allQuestions = await QuestionLoader.loadQuestions();
    if (_allQuestions.isNotEmpty) {
      _totalQuestions = _allQuestions.length;
      _currentQuestionIndex = 0;
      _loadCurrentQuestion();
    } else {
      print("⚠️ JSON load failed! No questions available.");
      _showErrorAndExit();
    }
  }

  void _loadCurrentQuestion() {
    if (_currentQuestionIndex < _allQuestions.length) {
      var q = _allQuestions[_currentQuestionIndex];
      setState(() {
        _question = q['text'];
        _hint = q['hint'] ?? "";
        _answers = List<String>.from(q['options']);
        _correctAnswerIndex = q['correctAnswerIndex'];
        _correctAnswerText = _answers[_correctAnswerIndex];
        _currentRound = q['id'] ?? _currentQuestionIndex + 1;
        _isLoading = false;
        _timeLeft = GameConfig.QUESTION_TIME;

        // Reset state for new question (but KEEP score)
        _selectedAnswerIndex = null;
        _isAnswered = false;
        _isLocked = false;
        _isTimeUp = false;
      });
      _startTimer();
      print("🎮 Loaded question ${_currentQuestionIndex + 1}/${_allQuestions.length}");
      print("🎮 Correct answer: ${_answers[_correctAnswerIndex]} (index: $_correctAnswerIndex)");
      print("🎮 Current total score: ${GameConfig.getPlayerScore(GameConfig.currentPlayerName)}");
    } else {
      // All questions completed - go to winner screen
      int finalScore = GameConfig.getPlayerScore(GameConfig.currentPlayerName);
      print("🎮 All questions completed! Final score: $finalScore");
      _navigateToWinnerScreen();
    }
  }

  void _showErrorAndExit() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Error"),
        content: const Text("Failed to load questions. Please check assets/questions.json"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pushNamedAndRemoveUntil(context, '/menu', (route) => false);
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  // ================= SOCKET HANDLER =================
  void _handleServerMessage(Map<String, dynamic> data) {
    print("📩 MESSAGE: ${data['type']}");

    if (!mounted) return;

    switch (data['type']) {
      case 'QUESTION':
        print("✅ QUESTION RECEIVED for round ${data['id'] ?? 'unknown'}");
        print("📝 RAW SERVER DATA: $data");

        setState(() {
          _question = data['question'];
          _hint = data['hint'] ?? "";
          _answers = List<String>.from(data['options']);

          if (data['correctAnswerIndex'] != null) {
            _correctAnswerIndex = data['correctAnswerIndex'] is int
                ? data['correctAnswerIndex']
                : int.parse(data['correctAnswerIndex'].toString());
          } else {
            _correctAnswerIndex = 0;
          }

          _correctAnswerText = _answers[_correctAnswerIndex];
          _timeLeft = data['time'] ?? GameConfig.QUESTION_TIME;
          _currentRound = data['id'] ?? _currentRound;

          print("🎯 Client _correctAnswerIndex set to: $_correctAnswerIndex");
          print("🎯 Correct answer text: ${_answers[_correctAnswerIndex]}");
          print("🎯 All options: $_answers");

          _isLoading = false;
          _selectedAnswerIndex = null;
          _isAnswered = false;
          _isLocked = false;
          _isTimeUp = false;
        });

        _startTimer();
        break;

      case 'ANSWER_RESULT':
        print("📩 ANSWER_RESULT: correct=${data['correct']}, points=${data['points']}");
        break;

      default:
        print("⚠️ Unknown message type: ${data['type']}");
    }
  }

  // ================= TIMER =================
  void _startTimer() {
    print("⏱ Timer started");

    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;

      setState(() {
        if (_timeLeft > 0 && !_isLocked) {
          _timeLeft--;
        }

        if (_timeLeft == 0 && !_isLocked) {
          print("⏰ TIME'S UP! Auto-locking...");
          _timer?.cancel();
          _isTimeUp = true;
          _lockAnswerTimeout();
        }
      });
    });
  }

  // ================= ANSWER =================
  void _selectAnswer(int index) {
    if (_isLocked || _isAnswered) return;

    setState(() {
      _selectedAnswerIndex = index;
    });
  }

  void _lockAnswerTimeout() {
    if (_isLocked) return;

    setState(() {
      _isLocked = true;
      _isAnswered = true;
      _timer?.cancel();
    });

    if (GameConfig.shouldUseBackend()) {
      NetworkService.sendAnswer("", 0);
    }

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _navigateToResult();
      }
    });
  }

  void _lockAnswer() {
    if (_isLocked) return;

    String selectedText = _selectedAnswerIndex != null ? _answers[_selectedAnswerIndex!] : "";

    print("🔒 ===== LOCKING ANSWER =====");
    print("🔒 Selected index: $_selectedAnswerIndex");
    print("🔒 Correct index: $_correctAnswerIndex");
    print("🔒 Selected text: $selectedText");
    print("🔒 Correct text: $_correctAnswerText");

    bool isCorrect = false;

    if (_selectedAnswerIndex == _correctAnswerIndex) {
      isCorrect = true;
      print("🔒 CORRECT by INDEX");
    }
    else if (selectedText == _correctAnswerText) {
      isCorrect = true;
      print("🔒 CORRECT by TEXT");
    }
    else {
      isCorrect = false;
      print("🔒 WRONG ANSWER");
    }

    print("🔒 Final result: ${isCorrect ? 'CORRECT' : 'WRONG'}");

    setState(() {
      _isLocked = true;
      _isAnswered = true;
      _timer?.cancel();
    });

    if (GameConfig.shouldUseBackend()) {
      int timeTaken = GameConfig.QUESTION_TIME - _timeLeft;
      String selectedAnswer = _answers[_selectedAnswerIndex ?? 0];
      print("📤 Sending answer to server: $selectedAnswer (time: ${timeTaken}s)");
      NetworkService.sendAnswer(selectedAnswer, timeTaken);
    }

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        _navigateToResult();
      }
    });
  }

  bool _hasSelectedAnswer() => _selectedAnswerIndex != null;

  // ================= NAVIGATION =================
  void _navigateToResult() {
    bool isTimeOut = _isTimeUp || !_hasSelectedAnswer();

    bool isCorrect = false;
    if (!isTimeOut && _selectedAnswerIndex != null) {
      String selectedText = _answers[_selectedAnswerIndex!];
      if (_selectedAnswerIndex == _correctAnswerIndex || selectedText == _correctAnswerText) {
        isCorrect = true;
      }
    }

    int earnedPoints = isCorrect ? 100 : 0;

    print("🎯 Result - isTimeOut: $isTimeOut, isCorrect: $isCorrect, points: $earnedPoints");

    // ✅ UPDATE SCORE HERE for single player
    if (isCorrect) {
      GameConfig.updateScore(GameConfig.currentPlayerName, earnedPoints);
      print("✅ Score updated! Total: ${GameConfig.getPlayerScore(GameConfig.currentPlayerName)}");
    }

    // For single player with JSON, move to next question on correct answer
    if (GameConfig.isSinglePlayer() && isCorrect && !isTimeOut) {
      _currentQuestionIndex++;
      // Check if this was the last question
      if (_currentQuestionIndex >= _allQuestions.length) {
        // All questions completed - go to winner screen
        int finalScore = GameConfig.getPlayerScore(GameConfig.currentPlayerName);
        print("🎮 All questions completed after this answer! Final score: $finalScore");
        _navigateToWinnerScreen();
      } else {
        _loadCurrentQuestion();
      }
      return;
    }

    // For wrong answer or timeout, go to result screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => RoundResultsScreen(
          isCorrect: isCorrect,
          isTimeOut: isTimeOut,
          timeLeft: _timeLeft,
          score: earnedPoints,
          playerName: GameConfig.currentPlayerName,
          totalPlayers: GameConfig.TOTAL_PLAYERS,
        ),
      ),
    );
  }

  void _navigateToWinnerScreen() {
    int finalScore = GameConfig.getPlayerScore(GameConfig.currentPlayerName);
    print("🎯 Navigating to WinnerScreen with final score: $finalScore");

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => WinnerScreen(
          playerName: GameConfig.currentPlayerName,
          score: finalScore,
          totalPlayers: GameConfig.TOTAL_PLAYERS,
        ),
      ),
    );
  }

  // ================= DISPOSE =================
  @override
  void dispose() {
    print("🧹 GameplayScreen disposed");

    if (GameConfig.shouldUseBackend()) {
      NetworkService.removeListener(_handleServerMessage);
    }
    _timer?.cancel();

    super.dispose();
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF040914),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Color(0xFFBAFF39)),
              const SizedBox(height: 20),
              const Text(
                "Loading question...",
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF040914),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Hide total question count for single player mode
              if (!GameConfig.isSinglePlayer())
                Text(
                  "QUESTION ${_currentQuestionIndex + 1}/$_totalQuestions",
                  style: const TextStyle(
                    color: Colors.white54,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              const SizedBox(height: 20),

              _buildTimer(),
              const SizedBox(height: 40),

              _buildQuestionCard(),
              const SizedBox(height: 30),

              ...List.generate(_answers.length, (index) {
                return Column(
                  children: [
                    _buildAnswerOption(
                      _answers[index],
                      index: index,
                      isSelected: _selectedAnswerIndex == index,
                      isCorrect: index == _correctAnswerIndex,
                      isLocked: _isLocked,
                      isTimeUp: _isTimeUp,
                      onTap: () => _selectAnswer(index),
                    ),
                    if (index < _answers.length - 1) const SizedBox(height: 12),
                  ],
                );
              }),

              const SizedBox(height: 30),

              _buildLockButton(),

              const SizedBox(height: 40),

              if (GameConfig.isMultiPlayer()) _buildPlayerStatus(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ================= TIMER UI =================
  Widget _buildTimer() {
    double progress = _timeLeft / GameConfig.QUESTION_TIME;
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: CircularProgressIndicator(
            value: progress,
            strokeWidth: 8,
            color: _timeLeft <= 10 ? const Color(0xFFFF4444) : const Color(0xFFBAFF39),
            backgroundColor: Colors.white.withOpacity(0.05),
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "$_timeLeft",
              style: TextStyle(
                color: _timeLeft <= 10 ? const Color(0xFFFF4444) : Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "SECONDS",
              style: TextStyle(
                color: _timeLeft <= 10 ? const Color(0xFFFF4444) : const Color(0xFFBAFF39),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ================= QUESTION CARD =================
  Widget _buildQuestionCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF12182B),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            height: 4,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.transparent, Color(0xFFD64DFF), Colors.transparent],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildChip("QUESTION #${_currentQuestionIndex + 1}", const Color(0xFF1D2A4D)),
                    _buildChip("✪ 100 PTS", Colors.transparent,
                        textColor: const Color(0xFFD64DFF)),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  _question,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                if (_hint.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    "Hint: $_hint",
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, Color bg, {Color textColor = Colors.cyanAccent}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ================= ANSWER OPTION =================
  Widget _buildAnswerOption(
      String text, {
        required int index,
        required bool isSelected,
        required bool isCorrect,
        required bool isLocked,
        required bool isTimeUp,
        required VoidCallback onTap,
      }) {
    Color backgroundColor = const Color(0xFF161B2E);
    Color textColor = Colors.white70;
    Color borderColor = Colors.transparent;
    Icon? trailingIcon;

    if (isLocked) {
      if (index == isCorrect) {
        backgroundColor = const Color(0xFF1D4A2A);
        textColor = const Color(0xFFBAFF39);
        borderColor = const Color(0xFFBAFF39);
        trailingIcon = const Icon(Icons.check_circle, color: Color(0xFFBAFF39), size: 20);
      } else if (isSelected && !isCorrect) {
        backgroundColor = const Color(0xFF4A2A2A);
        textColor = const Color(0xFFFF8888);
        borderColor = const Color(0xFFFF4444);
        trailingIcon = const Icon(Icons.cancel, color: Color(0xFFFF4444), size: 20);
      }
    } else if (isSelected && !isLocked) {
      backgroundColor = const Color(0xFF1A4A6A);
      textColor = Colors.white;
      borderColor = Colors.cyanAccent;
      trailingIcon = const Icon(Icons.check_circle, color: Colors.cyanAccent, size: 20);
    }

    return GestureDetector(
      onTap: isLocked ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: borderColor,
            width: borderColor != Colors.transparent ? 2 : 0,
          ),
          boxShadow: isSelected && !isLocked
              ? [BoxShadow(color: Colors.cyanAccent.withOpacity(0.2), blurRadius: 10)]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            if (trailingIcon != null) trailingIcon,
          ],
        ),
      ),
    );
  }

  // ================= LOCK BUTTON =================
  Widget _buildLockButton() {
    bool canLock = _hasSelectedAnswer() && !_isLocked && !_isTimeUp;
    return GestureDetector(
      onTap: canLock ? _lockAnswer : null,
      child: Container(
        width: double.infinity,
        height: 55,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: canLock && !_isLocked
              ? const LinearGradient(
            colors: [Color(0xFFBAFF39), Color(0xFF8FDF20)],
          )
              : const LinearGradient(
            colors: [Color(0xFF4A4A4A), Color(0xFF2A2A2A)],
          ),
          boxShadow: canLock && !_isLocked
              ? [
            BoxShadow(
              color: const Color(0xFFBAFF39).withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ]
              : null,
        ),
        child: Center(
          child: Text(
            _isLocked
                ? "ANSWER LOCKED ✓"
                : (_hasSelectedAnswer() ? "LOCK ANSWER" : "SELECT AN ANSWER FIRST"),
            style: TextStyle(
              color: canLock && !_isLocked ? const Color(0xFF040914) : Colors.white54,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
              fontSize: 16,
            ),
          ),
        ),
      ),
    );
  }

  // ================= PLAYER STATUS (Multiplayer only) =================
  Widget _buildPlayerStatus() {
    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "PLAYERS STATUS",
              style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Text(
              "Active",
              style: TextStyle(color: Color(0xFFBAFF39), fontSize: 12),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 3.5,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildMiniPlayer(GameConfig.currentPlayerName, "PLAYING", true, _isLocked),
            ...GameConfig.getOtherPlayers().map((name) {
              return _buildMiniPlayer(name, "PLAYING", true, false);
            }).toList(),
          ],
        ),
      ],
    );
  }

  Widget _buildMiniPlayer(String name, String status, bool active, bool answered) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1221),
        borderRadius: BorderRadius.circular(10),
        border: answered && name == GameConfig.currentPlayerName
            ? Border.all(color: const Color(0xFFBAFF39), width: 1)
            : null,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: Colors.white10,
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(fontSize: 10),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    color: active ? Colors.white : Colors.white24,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  answered ? "ANSWERED ✓" : status,
                  style: TextStyle(
                    color: answered && name == GameConfig.currentPlayerName
                        ? const Color(0xFFBAFF39)
                        : Colors.white24,
                    fontSize: 8,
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