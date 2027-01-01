// lib/screens/game_config.dart
import 'dart:math';

class GameConfig {
  // Game mode
  static String gameMode = 'multi'; // 'single' or 'multi'

  // ============ BACKEND CONFIGURATION ============
  static const bool USE_BACKEND = true;
  static const String SERVER_IP = "";
  static const int SERVER_PORT = 8080;
  // ===============================================

  // Player count settings
  static const int MULTI_PLAYER_COUNT = 3;
  static const int SINGLE_PLAYER_COUNT = 1;

  // Game progression settings
  static int currentRound = 1;
  static const int MAX_ROUNDS = 25;

  // Get total players based on game mode
  static int get TOTAL_PLAYERS {
    return gameMode == 'single' ? SINGLE_PLAYER_COUNT : MULTI_PLAYER_COUNT;
  }

  static const bool USE_TEST_PLAYERS = true;
  static const int COUNTDOWN_SECONDS = 5;
  static const int QUESTION_TIME = 30;
  static const int ROUND_POINTS = 100;

  static List<String> playerNames = [];
  static Map<String, int> playerScores = {};
  static String currentPlayerName = "";
  static Map<String, bool> playerReadyStatus = {};

  // Track survivors who passed each round
  static List<String> survivors = [];

  static List<String> testPlayerNames = [
    "NeonQueen", "ByteMaster", "ShadowBlade", "QuickMind",
    "RiddleRun", "FluxCap", "GlitchArt", "VoidWalker", "RedLion"
  ];

  static List<String> eliminatedPlayers = [];

  // ============ AVATARS (NEW) ============
  static const List<String> avatarList = [
    'assets/avatars/avatar1.jpg',
    'assets/avatars/avatar2.jpg',
    'assets/avatars/avatar3.jpg',
    'assets/avatars/avatar4.jpg',
  ];

  static Map<String, String> playerAvatars = {};

  static String pickRandomAvatar() {
    final used = playerAvatars.values.toSet();
    final available = avatarList.where((a) => !used.contains(a)).toList();
    final pool = available.isNotEmpty ? available : avatarList;
    return pool[Random().nextInt(pool.length)];
  }

  static void addPlayerAvatar(String name, String avatar) {
    playerAvatars[name] = avatar;
  }

  static String getAvatar(String name) {
    return playerAvatars[name] ?? avatarList.first;
  }

  static void assignAvatarsFromPlayerList() {
    final sorted = List<String>.from(playerNames)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    for (int i = 0; i < sorted.length; i++) {
      playerAvatars[sorted[i]] = avatarList[i % avatarList.length];
    }
  }
  // =======================================

  static void resetGame() {
    playerNames.clear();
    playerScores.clear();
    playerReadyStatus.clear();
    survivors.clear();
    eliminatedPlayers.clear();
    playerAvatars.clear();
    currentPlayerName = "";
    currentRound = 1;
  }

  static void markEliminated(String name) {
    if (!eliminatedPlayers.contains(name)) {
      eliminatedPlayers.add(name);
    }
  }

  static bool isEliminated(String name) {
    return eliminatedPlayers.contains(name);
  }

  static void addPlayer(String name) {
    if (!playerNames.contains(name)) {
      playerNames.add(name);
      playerScores[name] = 0;
      playerReadyStatus[name] = false;
    }
  }

  static void updatePlayerReady(String name, bool ready) {
    playerReadyStatus[name] = ready;
  }

  //  Smart updateScore - works for both single and multiplayer
  static void updateScore(String name, int points) {
    if (isSinglePlayer()) {
      // Single player: accumulate points (add)
      playerScores[name] = (playerScores[name] ?? 0) + points;
    } else {
      // Multiplayer: replace with total from server
      playerScores[name] = points;
    }
  }

  static List<String> getOtherPlayers() {
    return playerNames.where((name) => name != currentPlayerName).toList();
  }

  static bool isFull() {
    return playerNames.length == TOTAL_PLAYERS;
  }

  static List<String> getTestPlayers() {
    return testPlayerNames.take(TOTAL_PLAYERS - 1).toList();
  }

  static int getPlayerScore(String name) {
    return playerScores[name] ?? 0;
  }

  static List<String> getAllPlayerNames() {
    return List.from(playerNames);
  }

  static List<MapEntry<String, int>> getRankings() {
    List<MapEntry<String, int>> sorted = playerScores.entries.toList();
    sorted.sort((a, b) => b.value.compareTo(a.value));
    return sorted;
  }

  static bool isSinglePlayer() {
    return gameMode == 'single';
  }

  static bool isMultiPlayer() {
    return gameMode == 'multi';
  }

  static bool shouldUseBackend() {
    return gameMode == 'multi' && USE_BACKEND;
  }

  static bool isGameComplete() {
    return currentRound > MAX_ROUNDS;
  }

  static void nextRound() {
    currentRound++;
  }
}
