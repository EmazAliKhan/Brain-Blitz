// lib/screens/joinGameScreen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'waitingLobby.dart';
import 'gamePlay.dart';
import 'game_config.dart';
import '../services/network_service.dart';

class JoinGameScreen extends StatefulWidget {
  final String gameMode; // 'single' or 'multi'

  const JoinGameScreen({
    super.key,
    required this.gameMode,
  });

  @override
  State<JoinGameScreen> createState() => _JoinGameScreenState();
}

class _JoinGameScreenState extends State<JoinGameScreen> {
  final TextEditingController _aliasController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isConnecting = false;
  String _connectionError = "";

  //  Join-ack handling
  bool _waitingForJoinAck = false;
  Timer? _joinTimeout;

  @override
  void initState() {
    super.initState();
    GameConfig.resetGame();
    GameConfig.gameMode = widget.gameMode;
    _connectionError = "";

    if (GameConfig.shouldUseBackend()) {
      NetworkService.addListener(_handleJoinMessage);
    }
  }

  @override
  void dispose() {
    if (GameConfig.shouldUseBackend()) {
      NetworkService.removeListener(_handleJoinMessage);
    }
    _joinTimeout?.cancel();
    _aliasController.dispose();
    super.dispose();
  }

  //  Handle server responses to JOIN
  void _handleJoinMessage(Map<String, dynamic> data) {
    if (!mounted) return;

    switch (data['type']) {
      case 'PLAYER_LIST':
      // Server accepted us — this is the ack. Navigate to lobby.
        if (_waitingForJoinAck) {
          _waitingForJoinAck = false;
          _joinTimeout?.cancel();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const WaitingLobbyScreen()),
          );
        }
        break;

      case 'GAME_IN_PROGRESS':
        _waitingForJoinAck = false;
        _joinTimeout?.cancel();
        setState(() => _isConnecting = false);
        _showGameInProgressDialog(
          data['message'] ?? "Game is in progress. Please wait until the game is over.",
        );
        break;

      case 'ERROR':
        _waitingForJoinAck = false;
        _joinTimeout?.cancel();
        setState(() => _isConnecting = false);
        _showConnectionErrorDialog(data['message'] ?? "Join failed");
        break;
    }
  }

  void _showGameInProgressDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Game In Progress"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);   // close dialog
              Navigator.pop(context);   // go back to main menu
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _joinGame() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isConnecting = true;
      _connectionError = "";
    });

    String playerName = _aliasController.text.trim();
    GameConfig.currentPlayerName = playerName;
    GameConfig.addPlayer(playerName);

    // SINGLE PLAYER — always go directly to gameplay
    if (widget.gameMode == 'single') {
      print(" Single player mode - starting game directly");
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() {
            _isConnecting = false;
          });
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const GameplayScreen(),
            ),
          );
        }
      });
      return;
    }

    // MULTIPLAYER with backend
    if (GameConfig.shouldUseBackend()) {
      print(" Multiplayer mode - connecting to server");
      bool connected = await NetworkService.connectToServer();

      if (!connected) {
        setState(() {
          _isConnecting = false;
          _connectionError = "Failed to connect to server. Make sure the server is running.";
        });
        _showConnectionErrorDialog();
        return;
      }

      //  Send JOIN and wait for the server ack (PLAYER_LIST / GAME_IN_PROGRESS / ERROR)
      _waitingForJoinAck = true;
      NetworkService.joinGame(playerName);

      _joinTimeout = Timer(const Duration(seconds: 10), () {
        if (_waitingForJoinAck && mounted) {
          _waitingForJoinAck = false;
          setState(() => _isConnecting = false);
          _showConnectionErrorDialog("Server did not respond. Try again.");
        }
      });
      return;
    }

    // LOCAL MULTIPLAYER (testing without backend)
    print("📦 Local multiplayer mode - using test players");
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        setState(() {
          _isConnecting = false;
        });
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const WaitingLobbyScreen(),
          ),
        );
      }
    });
  }

  void _showConnectionErrorDialog([String? message]) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Connection Failed"),
        content: Text(message ?? _connectionError),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _isConnecting = false;
              });
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF040914),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.2),
            radius: 0.8,
            colors: [
              const Color(0xFF1A213A).withOpacity(0.5),
              const Color(0xFF040914),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: EdgeInsets.only(
                  top: 20,
                  bottom: bottomPadding + 20,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.gameMode == 'single' ? 'SINGLE PLAYER' : 'MULTIPLAYER',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFBAFF39),
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'BRAIN BLITZ',
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFFA1F1F6),
                          letterSpacing: 2,
                          shadows: [
                            Shadow(blurRadius: 15, color: const Color(0xFFA1F1F6).withOpacity(0.6)),
                          ],
                        ),
                      ),
                      const Text(
                        'COGNITIVE COMBAT ARENA',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 3,
                          color: Colors.white54,
                          fontWeight: FontWeight.w300,
                        ),
                      ),

                      const SizedBox(height: 40),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D1221).withOpacity(0.8),
                            borderRadius: BorderRadius.circular(35),
                            border: Border.all(color: Colors.white10),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.4),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "ENTER ALIAS",
                                style: TextStyle(
                                  color: Color(0xFFBAFF39),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 10),

                              TextFormField(
                                controller: _aliasController,
                                style: const TextStyle(color: Colors.white70),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter an alias';
                                  }
                                  if (value.trim().length < 3) {
                                    return 'Alias must be at least 3 characters';
                                  }
                                  if (value.trim().length > 15) {
                                    return 'Alias must be less than 15 characters';
                                  }
                                  return null;
                                },
                                decoration: InputDecoration(
                                  hintText: "Cyb3r_Seeker...",
                                  hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
                                  filled: true,
                                  fillColor: const Color(0xFF161B2E),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  errorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFFF4444), width: 1.5),
                                  ),
                                  focusedErrorBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: const BorderSide(color: Color(0xFFFF4444), width: 1.5),
                                  ),
                                  errorStyle: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFFFF8888),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                                ),
                              ),
                              const SizedBox(height: 25),

                              Container(
                                width: double.infinity,
                                height: 55,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF9BFFFF), Color(0xFF00E5FF)],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF00E5FF).withOpacity(0.3),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    )
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: _isConnecting ? null : _joinGame,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  child: _isConnecting
                                      ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: Color(0xFF040914),
                                    ),
                                  )
                                      : const Text(
                                    "START GAME",
                                    style: TextStyle(
                                      color: Color(0xFF040914),
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 20),

                              if (widget.gameMode == 'multi' && GameConfig.shouldUseBackend())
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.wifi, color: Colors.cyanAccent, size: 12),
                                      const SizedBox(width: 8),
                                      Text(
                                        "Connecting to ${GameConfig.SERVER_IP}:${GameConfig.SERVER_PORT}",
                                        style: TextStyle(
                                          color: Colors.white54,
                                          fontSize: 8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              if (widget.gameMode == 'single')
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.offline_bolt, color: Colors.greenAccent, size: 12),
                                      const SizedBox(width: 8),
                                      const Text(
                                        "Local Mode - Play Offline",
                                        style: TextStyle(
                                          color: Colors.white54,
                                          fontSize: 8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              const SizedBox(height: 10),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _isConnecting ? Icons.sync : Icons.more_horiz,
                                    color: const Color(0xFFBAFF39),
                                    size: 28,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isConnecting
                                        ? "CONNECTING..."
                                        : (widget.gameMode == 'single'
                                        ? "READY TO PLAY"
                                        : "READY TO PLAY"),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 9,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 10),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
