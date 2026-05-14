import 'dart:io';
import 'dart:convert';
import '../screen/game_config.dart';

class NetworkService {
  static Socket? _socket;
  static bool _isConnected = false;

  static final List<Function(Map<String, dynamic>)> _listeners = [];

  static Function(String)? onError;
  static Function()? onDisconnected;
  static String? _currentPlayerName;

  static final List<Map<String, dynamic>> _pendingMessages = [];

  // ========================= CONNECT =========================
  static Future<bool> connectToServer() async {
    try {
      _socket = await Socket.connect(GameConfig.SERVER_IP, GameConfig.SERVER_PORT);
      _isConnected = true;

      _socket!.listen(
            (List<int> data) {
          String message = utf8.decode(data);
          _handleServerMessage(message);
        },
        onError: (error) {
          onError?.call(error.toString());
          _isConnected = false;
        },
        onDone: () {
          onDisconnected?.call();
          _isConnected = false;
        },
      );

      return true;
    } catch (e) {
      onError?.call(e.toString());
      return false;
    }
  }

  // ========================= HANDLE MESSAGE =========================
  static void _handleServerMessage(String message) {
    try {
      List<String> messages = message.split('\n');

      for (String msg in messages) {
        if (msg.trim().isEmpty) continue;

        Map<String, dynamic> data = jsonDecode(msg);

        if (_listeners.isEmpty) {
          _pendingMessages.add(data);
        } else {
          for (var listener in _listeners) {
            listener(data);
          }
        }
      }
    } catch (e) {
      // Parse error silently handled
    }
  }

  // ========================= LISTENER MANAGEMENT =========================
  static void addListener(Function(Map<String, dynamic>) listener) {
    _listeners.add(listener);

    if (_pendingMessages.isNotEmpty) {
      for (var msg in _pendingMessages) {
        listener(msg);
      }
    }
  }

  static void removeListener(Function(Map<String, dynamic>) listener) {
    _listeners.remove(listener);
  }

  // ========================= SEND METHODS =========================
  static void sendMessage(Map<String, dynamic> message) {
    if (_socket != null && _isConnected) {
      String jsonMessage = jsonEncode(message);
      _socket!.write("$jsonMessage\n");
    }
  }

  static void joinGame(String playerName) {
    _currentPlayerName = playerName;
    sendMessage({"type": "JOIN", "name": playerName});
  }

  static void sendAnswer(String answer, int timeTaken) {
    sendMessage({
      "type": "ANSWER",
      "answer": answer,
      "timeTaken": timeTaken
    });
  }

  static void sendReadyStatus(bool isReady) {
    sendMessage({
      "type": "READY",
      "ready": isReady
    });
  }

  // ========================= DISCONNECT =========================
  static void disconnect() {
    _socket?.destroy();
    _socket = null;
    _isConnected = false;

    _pendingMessages.clear();
    _listeners.clear();
  }

  // ========================= GETTERS =========================
  static bool get isConnected => _isConnected;
  static String? get currentPlayerName => _currentPlayerName;
}