// lib/screens/winnerScreen.dart
import 'package:flutter/material.dart';
import 'mainMenu.dart';
import 'game_config.dart';
import '../services/network_service.dart';

class WinnerScreen extends StatefulWidget {
  final String playerName;
  final int score;
  final int totalPlayers;

  const WinnerScreen({
    super.key,
    required this.playerName,
    required this.score,
    required this.totalPlayers,
  });

  @override
  State<WinnerScreen> createState() => _WinnerScreenState();
}

class _WinnerScreenState extends State<WinnerScreen> {
  Map<String, int> _finalScores = {};
  bool _isLoading = true;
  List<MapEntry<String, int>> _allRankings = [];
  String _winnerName = "";
  int _winnerScore = 0;

  @override
  void initState() {
    super.initState();
    print("🏆 WinnerScreen initState");

    if (GameConfig.shouldUseBackend()) {
      NetworkService.addListener(_handleServerMessage);
      NetworkService.onDisconnected = _handleDisconnect;

      // Get final scores from GameConfig
      _finalScores = Map.from(GameConfig.playerScores);
      _updateRankings();
      _isLoading = false;
    } else {
      // Local mode - use existing scores
      _finalScores = Map.from(GameConfig.playerScores);
      _updateRankings();
      _isLoading = false;
    }

    print("🏆 Final scores: $_finalScores");
    print("🏆 Rankings: $_allRankings");
    print("🏆 Winner: $_winnerName with $_winnerScore points");
  }

  void _updateRankings() {
    // Sort by score (highest first)
    List<MapEntry<String, int>> sorted = _finalScores.entries.toList();
    sorted.sort((a, b) => b.value.compareTo(a.value));
    _allRankings = sorted;

    // Set winner (first in sorted list)
    if (_allRankings.isNotEmpty) {
      _winnerName = _allRankings[0].key;
      _winnerScore = _allRankings[0].value;
    }
  }

  void _handleServerMessage(Map<String, dynamic> data) {
    print("Winner screen received: $data");

    switch (data['type']) {
      case 'GAME_END':
        setState(() {
          if (data['scores'] != null) {
            Map<String, dynamic> scores = data['scores'];
            scores.forEach((name, score) {
              _finalScores[name] = score;
            });
          }
          _updateRankings();
          _isLoading = false;
        });
        break;

      case 'ERROR':
        _showErrorDialog(data['message'] ?? "Server error");
        break;
    }
  }

  void _handleDisconnect() {
    _showErrorDialog("Lost connection to server");
  }

  void _showErrorDialog(String message) {
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text("Connection Error"),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    if (GameConfig.shouldUseBackend()) {
      NetworkService.removeListener(_handleServerMessage);
      NetworkService.onDisconnected = null;
    }
    super.dispose();
  }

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
                "Loading final results...",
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
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 30),
              _buildWinnerBanner(),
              const SizedBox(height: 30),

              // ✅ Show actual winner (highest score), not current player
              _buildMainWinnerCard(_winnerName, _winnerScore),
              const SizedBox(height: 40),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "RANKINGS",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      letterSpacing: 2,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: _buildRankings(),
              ),

              const SizedBox(height: 30),

              Padding(
                padding: const EdgeInsets.all(24.0),
                child: _buildPlayAgainButton(context),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWinnerBanner() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text("🏆 ", style: TextStyle(fontSize: 32)),
        Column(
          children: [
            Text(
              'WINNER!',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: const Color(0xFFA1F1F6),
                shadows: [
                  Shadow(
                    blurRadius: 15,
                    color: const Color(0xFFA1F1F6).withOpacity(0.6),
                  ),
                ],
              ),
            ),
            const Text(
              "BLITZ PROTOCOL COMPLETE",
              style: TextStyle(
                color: Color(0xFFBAFF39),
                letterSpacing: 1.5,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMainWinnerCard(String playerName, int score) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1221),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: Colors.white10),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.15),
            blurRadius: 40,
            spreadRadius: -10,
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            top: -15,
            right: -15,
            child: CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFD64DFF),
              child: const Icon(Icons.star, color: Colors.white, size: 20),
            ),
          ),
          Column(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Colors.cyanAccent, Colors.purpleAccent],
                  ),
                ),
                child: CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.blueGrey,
                  child: Text(
                    playerName[0].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                playerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const Text(
                "MASTER INQUISITOR",
                style: TextStyle(
                  color: Colors.white38,
                  letterSpacing: 1.2,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 25),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    const Text(
                      "SCORE",
                      style: TextStyle(
                        color: Colors.white30,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "$score",
                      style: const TextStyle(
                        color: Color(0xFFBAFF39),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRankings() {
    List<MapEntry<String, int>> rankings = _allRankings;
    List<Widget> rankingWidgets = [];

    // Show ALL players (including winner) with correct ranks
    for (int i = 0; i < rankings.length; i++) {
      rankingWidgets.add(
        _buildRankItem(i + 1, rankings[i].key, "${rankings[i].value}"),
      );
      if (i < rankings.length - 1) {
        rankingWidgets.add(const SizedBox(height: 8));
      }
    }

    if (rankingWidgets.isEmpty) {
      rankingWidgets.add(
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0D1221),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: Text(
              "No players",
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
          ),
        ),
      );
    }

    return Column(children: rankingWidgets);
  }

  Widget _buildRankItem(int rank, String name, String score) {
    // ✅ Highlight the current player's name if they are the winner
    bool isCurrentPlayerWinner = (name == widget.playerName && rank == 1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1221),
        borderRadius: BorderRadius.circular(12),
        border: isCurrentPlayerWinner
            ? Border.all(color: const Color(0xFFBAFF39), width: 1)
            : null,
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            child: Text(
              "$rank",
              style: TextStyle(
                color: rank == 1 ? const Color(0xFFBAFF39) : Colors.white30,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          CircleAvatar(
            radius: 14,
            backgroundColor: Colors.white10,
            child: Text(
              name[0].toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                color: rank == 1 ? const Color(0xFFBAFF39) : Colors.white54,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                color: rank == 1 ? const Color(0xFFBAFF39) : Colors.white,
                fontWeight: rank == 1 ? FontWeight.bold : FontWeight.w600,
                fontSize: 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: rank == 1 ? const Color(0xFFBAFF39).withOpacity(0.2) : Colors.white10,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              score,
              style: TextStyle(
                color: rank == 1 ? const Color(0xFFBAFF39) : Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayAgainButton(BuildContext context) {
    return GestureDetector(
      onTap: () {
        GameConfig.resetGame();

        if (GameConfig.shouldUseBackend()) {
          NetworkService.disconnect();
        }

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const MainMenuScreen()),
              (Route<dynamic> route) => false,
        );
      },
      child: Container(
        width: double.infinity,
        height: 65,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(35),
          gradient: const LinearGradient(
            colors: [Color(0xFF9BFFFF), Color(0xFF00E5FF)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00E5FF).withOpacity(0.3),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: const Center(
          child: Text(
            "PLAY AGAIN",
            style: TextStyle(
              color: Color(0xFF040914),
              fontWeight: FontWeight.w900,
              fontSize: 18,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}