// lib/screens/resultScreen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'winnerScreen.dart';
import 'game_config.dart';
import '../services/network_service.dart';

class RoundResultsScreen extends StatefulWidget {
  final bool isCorrect;
  final bool isTimeOut;
  final int timeLeft;
  final int score;
  final String playerName;
  final int totalPlayers;

  const RoundResultsScreen({
    super.key,
    required this.isCorrect,
    required this.isTimeOut,
    required this.timeLeft,
    required this.score,
    required this.playerName,
    required this.totalPlayers,
  });

  @override
  State<RoundResultsScreen> createState() => _RoundResultsScreenState();
}

class _RoundResultsScreenState extends State<RoundResultsScreen> {
  int _countdown = 5;
  Timer? _timer;
  Timer? _dataTimeout;

  List<String> _currentSurvivors = [];
  List<String> _eliminatedPlayers = [];

  Map<String, int> _roundPoints = {};
  Map<String, int> _totalPoints = {};

  bool _hasReceivedRoundResult = false;
  bool _isNavigating = false;
  bool _countdownStarted = false;
  bool _isWaitingForNextRound = false;

  @override
  void initState() {
    super.initState();

    if (GameConfig.shouldUseBackend()) {
      NetworkService.addListener(_handleServerMessage);
      NetworkService.sendMessage({"type": "GET_ROUND_RESULTS"});

      _dataTimeout = Timer(const Duration(seconds: 6), () {
        if (!_hasReceivedRoundResult && mounted) {
          print("⚠️ Timeout waiting for server");
          setState(() {
            _hasReceivedRoundResult = true;
            if (widget.isCorrect && !widget.isTimeOut) {
              _currentSurvivors = [widget.playerName];
            } else {
              _eliminatedPlayers = [widget.playerName];
            }
          });
        }
      });
    } else {
      _currentSurvivors = List.from(GameConfig.getAllPlayerNames());
      _updateEliminatedList();
      _hasReceivedRoundResult = true;
      _startCountdownIfNeeded();
    }
  }

  void _handleServerMessage(Map<String, dynamic> data) {
    if (!mounted || _isNavigating) return;

    switch (data['type']) {
      case 'ROUND_RESULT':
        _dataTimeout?.cancel();

        print("🎯 ROUND_RESULT received: $data");

        setState(() {
          _currentSurvivors = List<String>.from(data['survivors'] ?? []);
          GameConfig.survivors = _currentSurvivors;

          _roundPoints.clear();
          _totalPoints.clear();

          if (data['roundPoints'] != null) {
            data['roundPoints'].forEach((k, v) {
              _roundPoints[k] = v;
            });
          }

          if (data['totalPoints'] != null) {
            data['totalPoints'].forEach((k, v) {
              _totalPoints[k] = v;
              GameConfig.updateScore(k, v);
            });
          }

          _updateEliminatedList();
          _hasReceivedRoundResult = true;

          print("🎯 Survivors: $_currentSurvivors");
          print("🎯 Eliminated: $_eliminatedPlayers");
          print("🎯 Total Points: $_totalPoints");
        });

        _startCountdownIfNeeded();
        break;

      case 'NEXT_ROUND':
        if (_isNavigating) return;

        _timer?.cancel();

        if (_currentSurvivors.contains(widget.playerName)) {
          _isNavigating = true;
          Navigator.pushReplacementNamed(context, '/game');
        }
        break;

      case 'GAME_END':
        if (_isNavigating) return;

        _timer?.cancel();
        _navigateToWinnerScreen();
        break;
    }
  }

  void _updateEliminatedList() {
    List<String> allPlayers = GameConfig.getAllPlayerNames();

    if (_currentSurvivors.isEmpty) {
      _eliminatedPlayers = [];
      return;
    }

    _eliminatedPlayers = allPlayers.where((p) => !_currentSurvivors.contains(p)).toList();
  }

  void _startCountdownIfNeeded() {
    bool survived = _currentSurvivors.contains(widget.playerName);

    if (_hasReceivedRoundResult && survived && !_countdownStarted && !_isNavigating) {
      _countdownStarted = true;
      _startCountdown();
    }
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isNavigating) return;

      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          timer.cancel();
          _handleCountdownComplete();
        }
      });
    });
  }

  void _handleCountdownComplete() {
    int survivorsCount = _currentSurvivors.length;

    if (_hasReceivedRoundResult && survivorsCount == 1) {
      _navigateToWinnerScreen();
      return;
    }

    setState(() {
      _isWaitingForNextRound = true;
    });
  }

  void _navigateToWinnerScreen() {
    if (_isNavigating) return;

    _isNavigating = true;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => WinnerScreen(
          playerName: widget.playerName,
          score: GameConfig.getPlayerScore(widget.playerName),
          totalPlayers: widget.totalPlayers,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _dataTimeout?.cancel();
    NetworkService.removeListener(_handleServerMessage);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color bgColor = Color(0xFF050B18);
    const Color accentCyan = Color(0xFF00E5FF);
    const Color accentGreen = Color(0xFF76FF03);

    // Show loading spinner while waiting for server data
    if (!_hasReceivedRoundResult) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: accentGreen),
              const SizedBox(height: 20),
              const Text(
                "Loading round results...",
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Text(
                "Waiting for server",
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    final survivorsCount = _currentSurvivors.length;
    final eliminatedCount = _eliminatedPlayers.length;
    final playerSurvived = _currentSurvivors.contains(widget.playerName);
    final roundPoints = _roundPoints[widget.playerName] ?? widget.score;
    final totalScore = _totalPoints[widget.playerName] ?? GameConfig.getPlayerScore(widget.playerName);
    final isSinglePlayer = GameConfig.isSinglePlayer();

    // Show waiting for next round (after countdown)
    if (_isWaitingForNextRound && !_isNavigating) {
      return Scaffold(
        backgroundColor: bgColor,
        body: Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            margin: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1221),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accentGreen.withOpacity(0.3)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: Color(0xFFBAFF39), strokeWidth: 3),
                const SizedBox(height: 16),
                Text(
                  "Waiting for next round...",
                  style: TextStyle(color: accentGreen, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  "${survivorsCount} players remain",
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: SingleChildScrollView(  // ✅ Added to fix overflow
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 40),
                // Round Status
                Text(
                  widget.isTimeOut ? "TIME'S UP!" : (widget.isCorrect ? "CORRECT!" : "WRONG ANSWER!"),
                  style: TextStyle(
                    color: widget.isCorrect
                        ? accentGreen
                        : (widget.isTimeOut ? const Color(0xFFFFAA44) : const Color(0xFFFF4444)),
                    fontSize: 18,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'ROUND RESULTS',
                  style: TextStyle(color: Colors.white70, letterSpacing: 2, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),

                // Score Display
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: widget.isCorrect ? Colors.green.withOpacity(0.1) : Colors.white10,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: widget.isCorrect ? accentGreen.withOpacity(0.3) : Colors.white10,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '+$roundPoints',
                        style: TextStyle(
                          color: widget.isCorrect ? accentCyan : Colors.white38,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'THIS ROUND',
                        style: TextStyle(
                          color: widget.isCorrect ? accentGreen : Colors.white38,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Divider(color: widget.isCorrect ? accentGreen.withOpacity(0.3) : Colors.white10, height: 1),
                      const SizedBox(height: 8),
                      Text(
                        'TOTAL: $totalScore',
                        style: TextStyle(
                          color: widget.isCorrect ? Colors.white70 : Colors.white38,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'BLITZ POINTS',
                        style: TextStyle(
                          color: widget.isCorrect ? accentGreen : Colors.white38,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // Survivors Section
                if (!isSinglePlayer && survivorsCount > 0) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.check_circle, color: accentGreen, size: 18),
                          const SizedBox(width: 6),
                          const Text('SURVIVORS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: Text('$survivorsCount PLAYERS', style: TextStyle(color: accentGreen, fontSize: 9)),
                      )
                    ],
                  ),
                  const SizedBox(height: 12),

                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.5,
                    children: _buildSurvivorsList(),
                  ),
                  const SizedBox(height: 24),
                ],

                // Eliminated Section
                if (!isSinglePlayer && eliminatedCount > 0) ...[
                  Row(
                    children: [
                      Icon(Icons.cancel, color: Colors.redAccent, size: 18),
                      const SizedBox(width: 6),
                      const Text('ELIMINATED', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ..._buildEliminatedList(),
                ],

                // Single Player Message
                if (isSinglePlayer)
                  Container(
                    padding: const EdgeInsets.all(20),
                    margin: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: widget.isCorrect ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: widget.isCorrect ? accentGreen.withOpacity(0.3) : Colors.red.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          widget.isCorrect ? Icons.emoji_events : Icons.sentiment_dissatisfied,
                          color: widget.isCorrect
                              ? const Color(0xFFBAFF39)
                              : (widget.isTimeOut ? const Color(0xFFFFAA44) : const Color(0xFFFF8888)),
                          size: 40,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.isCorrect ? "Great Job!" : (widget.isTimeOut ? "Time's Up!" : "Wrong Answer!"),
                          style: TextStyle(
                            color: widget.isCorrect ? accentGreen : (widget.isTimeOut ? const Color(0xFFFFAA44) : const Color(0xFFFF8888)),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.isCorrect ? "You earned +$roundPoints points!" : "Your total score: $totalScore",
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        if (widget.isCorrect) ...[
                          const SizedBox(height: 4),
                          Text("Total: $totalScore", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        ],
                      ],
                    ),
                  ),

                const SizedBox(height: 20),

                // Countdown Timer (only for survivors)
                if (widget.isCorrect && _countdownStarted && !_isWaitingForNextRound && playerSurvived) ...[
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 50,
                        height: 50,
                        child: CircularProgressIndicator(
                          value: _countdown / 5,
                          color: accentGreen,
                          strokeWidth: 3,
                          backgroundColor: Colors.white10,
                        ),
                      ),
                      Text("$_countdown", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    survivorsCount == 1 ? "MOVING TO WINNER SCREEN IN ${_countdown}S..." : "NEXT ROUND IN ${_countdown}S...",
                    style: const TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 1),
                  ),
                  const SizedBox(height: 20),
                ],

                // Game Over Button
                if (!widget.isCorrect || !playerSurvived)
                  Container(
                    width: double.infinity,
                    height: 45,
                    margin: const EdgeInsets.only(bottom: 30),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamedAndRemoveUntil(context, '/menu', (route) => false);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF4444),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text("GAME OVER", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                  ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSurvivorsList() {
    List<Widget> survivors = [];

    for (String name in _currentSurvivors) {
      bool isUser = name == widget.playerName;
      int playerPoints = _totalPoints[name] ?? GameConfig.getPlayerScore(name);
      survivors.add(_buildPlayerCard(name, "$playerPoints", isUser: isUser));
    }
    return survivors;
  }

  List<Widget> _buildEliminatedList() {
    List<Widget> eliminated = [];

    for (String name in _eliminatedPlayers) {
      String status = "ELIMINATED";
      if (name == widget.playerName && widget.isTimeOut) {
        status = "TIMED OUT";
      } else if (name == widget.playerName && !widget.isCorrect) {
        status = "WRONG ANSWER";
      }
      int playerPoints = _totalPoints[name] ?? GameConfig.getPlayerScore(name);
      eliminated.add(_buildEliminatedTile(name, status, "$playerPoints"));
      eliminated.add(const SizedBox(height: 6));
    }
    return eliminated;
  }

  Widget _buildPlayerCard(String name, String points, {bool isUser = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1930),
        borderRadius: BorderRadius.circular(12),
        border: isUser ? Border.all(color: const Color(0xFF76FF03), width: 1) : null,
      ),
      child: Row(
        children: [
          const SizedBox(width: 10),
          CircleAvatar(
            backgroundColor: isUser ? Colors.white10 : Colors.blueGrey,
            radius: 14,
            child: isUser ? const Text("YOU", style: TextStyle(fontSize: 8, color: Color(0xFF76FF03))) : null,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11), overflow: TextOverflow.ellipsis),
                Text("$points PTS", style: const TextStyle(color: Colors.white54, fontSize: 9)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEliminatedTile(String name, String status, String points) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.03), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const CircleAvatar(backgroundColor: Colors.white10, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Colors.white38, fontWeight: FontWeight.w500, fontSize: 11), overflow: TextOverflow.ellipsis),
                Text("$points PTS", style: const TextStyle(color: Colors.white24, fontSize: 9)),
              ],
            ),
          ),
          Text(status, style: const TextStyle(color: Colors.redAccent, fontSize: 9, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}