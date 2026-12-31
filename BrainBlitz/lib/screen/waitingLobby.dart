// lib/screens/waitingLobby.dart
import 'package:flutter/material.dart';
import 'gamePlay.dart';
import 'game_config.dart';
import '../services/network_service.dart';

class WaitingLobbyScreen extends StatefulWidget {
  const WaitingLobbyScreen({super.key});

  @override
  State<WaitingLobbyScreen> createState() => _WaitingLobbyScreenState();
}

class _WaitingLobbyScreenState extends State<WaitingLobbyScreen> {
  bool isReady = true;
  bool isCountdownActive = false;
  int countdown = GameConfig.COUNTDOWN_SECONDS;
  Map<String, bool> playerReadyStatus = {};
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    print("WaitingLobby init");

    if (GameConfig.shouldUseBackend()) {
      NetworkService.addListener(_handleServerMessage);
      NetworkService.onDisconnected = _handleDisconnect;
      NetworkService.onError = _handleError;

      // Auto ready current player
      playerReadyStatus[GameConfig.currentPlayerName] = true;
      NetworkService.sendReadyStatus(true);

      //  Request current player list from server
      NetworkService.sendMessage({"type": "GET_PLAYERS"});

      checkAllPlayersReady();
    } else {
       _initializeLocalPlayers();
    }
  }

  void _handleServerMessage(Map<String, dynamic> data) {
    print(" Lobby received: ${data['type']}");
    print(" Full data: $data");

    if (!mounted) return;

    switch (data['type']) {
      case 'PLAYER_JOINED':
        setState(() {
          GameConfig.addPlayer(data['name']);
          playerReadyStatus[data['name']] = true;
          print("Player joined: ${data['name']}");
          print("Current players: ${GameConfig.getAllPlayerNames()}");
        });
        checkAllPlayersReady();
        break;

      case 'PLAYER_LIST':
        setState(() {
          List<String> players = List<String>.from(data['players']);
          print("Received player list: $players");
          for (String player in players) {
            if (!GameConfig.playerNames.contains(player)) {
              GameConfig.addPlayer(player);
              playerReadyStatus[player] = true;
            }
          }
          print("Updated players: ${GameConfig.getAllPlayerNames()}");
        });
        checkAllPlayersReady();
        break;

      case 'PLAYER_READY':
        setState(() {
          playerReadyStatus[data['name']] = data['ready'];
          checkAllPlayersReady();
        });
        break;

      case 'GAME_START_COUNTDOWN':
        print(" COUNTDOWN RECEIVED: ${data['seconds']} ");
        if (!isCountdownActive) {
          setState(() {
            isCountdownActive = true;
            countdown = data['seconds'];
          });
          _runCountdown();
        }
        break;

      case 'GAME_START':
        print(" GAME START RECEIVED");
        navigateToGameplay();
        break;

      case 'ERROR':
        _showErrorDialog(data['message'] ?? "Server error");
        break;
    }
  }

  void _handleDisconnect() {
    _showErrorDialog("Lost connection to server");
  }

  void _handleError(String error) {
    _showErrorDialog(error);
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

  void _initializeLocalPlayers() {
    playerReadyStatus[GameConfig.currentPlayerName] = true;

    if (GameConfig.USE_TEST_PLAYERS) {
      List<String> testPlayers = GameConfig.getTestPlayers();
      int delay = 1;

      for (int i = 0; i < testPlayers.length; i++) {
        Future.delayed(Duration(seconds: delay), () {
          if (mounted) {
            setState(() {
              GameConfig.addPlayer(testPlayers[i]);
              playerReadyStatus[testPlayers[i]] = true;
              print("Local test player added: ${testPlayers[i]}");
            });
            checkAllPlayersReady();
          }
        });
        delay++;
      }
    } else {
      checkAllPlayersReady();
    }
  }

  void toggleReady() {
    print("Ready button disabled - players are automatically ready");
  }

  void checkAllPlayersReady() {
    bool allReady = true;
    print("Checking all players ready...");
    print("Current players: ${GameConfig.getAllPlayerNames()}");

    for (String player in GameConfig.getAllPlayerNames()) {
      bool isPlayerReady = playerReadyStatus[player] == true;
      print(" Player: $player, Ready: $isPlayerReady");
      if (!isPlayerReady) {
        allReady = false;
        break;
      }
    }

    print("All ready: $allReady, Full: ${GameConfig.isFull()}, Countdown active: $isCountdownActive");

    if (allReady && GameConfig.isFull() && !isCountdownActive) {
      print(" ALL PLAYERS READY! STARTING COUNTDOWN!");
      startCountdown();
    }
  }

  int getReadyCount() {
    return playerReadyStatus.values.where((v) => v == true).length;
  }

  void startCountdown() {
    setState(() {
      isCountdownActive = true;
      countdown = GameConfig.COUNTDOWN_SECONDS;
    });

    if (GameConfig.shouldUseBackend()) {
      NetworkService.sendMessage({"type": "START_COUNTDOWN"});
    }

    _runCountdown();
  }

  void _runCountdown() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && isCountdownActive) {
        setState(() {
          countdown--;
        });

        if (countdown > 0) {
          _runCountdown();
        } else {
          navigateToGameplay();
        }
      }
    });
  }

  // the guard lives here now — callers must NOT set _isNavigating themselves
  void navigateToGameplay() {
    if (_isNavigating) return;
    _isNavigating = true;

    print("Navigating to GameplayScreen");
    print("Final players: ${GameConfig.getAllPlayerNames()}");

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const GameplayScreen(),
      ),
    );
  }

  @override
  void dispose() {
    print("Lobby disposed");
    if (GameConfig.shouldUseBackend()) {
      NetworkService.removeListener(_handleServerMessage);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalPlayers = GameConfig.TOTAL_PLAYERS;
    final currentPlayers = GameConfig.getAllPlayerNames().length;
    final allPlayersJoined = currentPlayers == totalPlayers;
    final readyCount = getReadyCount();
    final allPlayersReady = (readyCount == totalPlayers) && allPlayersJoined;
    final playerList = GameConfig.getAllPlayerNames();

    return Scaffold(
      backgroundColor: const Color(0xFF040914),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 20),
              _buildStatusBadge(allPlayersReady),
              const SizedBox(height: 20),

              Text(
                allPlayersReady ? "GAME STARTING!" : "Waiting for\nplayers...",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                allPlayersReady
                    ? "All players ready!"
                    : "Players: $currentPlayers / $totalPlayers",
                style: const TextStyle(color: Colors.white54, letterSpacing: 1.5),
              ),
              const SizedBox(height: 30),

              _buildPlayerCard(
                name: GameConfig.currentPlayerName,
                status: "READY TO BLITZ",
                imageUrl: "https://via.placeholder.com/150",
                isMe: true,
                isReady: true,
              ),
              const SizedBox(height: 16),

              _buildOtherPlayersGrid(playerList),

              const SizedBox(height: 40),

              _buildCountdownCard(
                readyCount: readyCount,
                totalPlayers: totalPlayers,
                isReady: true,
                allReady: allPlayersReady,
                isCountdownActive: isCountdownActive,
                countdown: countdown,
                onReadyPressed: toggleReady,
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool allReady) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161B2E),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: allReady ? const Color(0xFFBAFF39) : const Color(0xFFFFAA44),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            allReady ? "GAME READY!" : "LOBBY ACTIVE",
            style: TextStyle(
              color: allReady ? const Color(0xFFBAFF39) : const Color(0xFFFFAA44),
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerCard({
    required String name,
    required String status,
    required String imageUrl,
    bool isMe = false,
    bool isReady = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1221),
        borderRadius: BorderRadius.circular(24),
        border: isMe ? Border.all(color: Colors.cyan.withOpacity(0.3)) : null,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundImage: NetworkImage(imageUrl),
            child: isMe ? const Icon(Icons.person, color: Colors.white) : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  status,
                  style: TextStyle(
                    color: isReady ? const Color(0xFFBAFF39) : Colors.cyanAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (isReady)
            const Icon(Icons.check_circle, color: Color(0xFFBAFF39), size: 28)
          else if (isMe)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white10,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                "NOT READY",
                style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOtherPlayersGrid(List<String> players) {
    List<String> otherPlayers = players.where((p) => p != GameConfig.currentPlayerName).toList();
    if (otherPlayers.isEmpty) return const SizedBox.shrink();

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 0.9,
      children: otherPlayers.map((name) {
        return _buildSmallPlayerCard(
          name: name,
          imageUrl: "https://via.placeholder.com/150",
          isConnected: true,
          isReady: playerReadyStatus[name] ?? true,
        );
      }).toList(),
    );
  }

  Widget _buildSmallPlayerCard({
    required String name,
    required String imageUrl,
    bool isConnected = false,
    bool isReady = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1221),
        borderRadius: BorderRadius.circular(20),
        border: isReady ? Border.all(color: const Color(0xFFBAFF39), width: 2) : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 30,
            backgroundImage: NetworkImage(imageUrl),
            child: !isConnected ? const Icon(Icons.person, color: Colors.white) : null,
          ),
          const SizedBox(height: 8),
          Text(
            name,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isReady ? const Color(0xFFBAFF39).withOpacity(0.2) : const Color(0xFFFFAA44).withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              isReady ? "READY" : "NOT READY",
              style: TextStyle(
                color: isReady ? const Color(0xFFBAFF39) : const Color(0xFFFFAA44),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountdownCard({
    required int readyCount,
    required int totalPlayers,
    required bool isReady,
    required bool allReady,
    required bool isCountdownActive,
    required int countdown,
    required VoidCallback onReadyPressed,
  }) {
    final buttonText = "READY TO BLITZ";
    final buttonGradient = const LinearGradient(colors: [Color(0xFF9BFFFF), Color(0xFF00E5FF)]);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF12182B),
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 20)],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: CircularProgressIndicator(
                  value: isCountdownActive
                      ? (countdown / GameConfig.COUNTDOWN_SECONDS)
                      : (readyCount / totalPlayers),
                  strokeWidth: 6,
                  color: allReady ? const Color(0xFFBAFF39) : const Color(0xFF00E5FF),
                  backgroundColor: Colors.white10,
                ),
              ),
              Text(
                isCountdownActive ? "$countdown" : "$readyCount/$totalPlayers",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            isCountdownActive
                ? "GAME STARTING IN $countdown..."
                : (allReady ? "ALL PLAYERS READY!" : "WAITING FOR PLAYERS"),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 20),
            child: Text(
              "Lock in your focus. The blitz is about to begin.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            height: 55,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: buttonGradient,
            ),
            child: Center(
              child: Text(
                buttonText,
                style: const TextStyle(
                  color: Color(0xFF040914),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
