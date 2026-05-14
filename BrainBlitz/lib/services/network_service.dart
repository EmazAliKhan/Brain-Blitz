import 'dart:io';
import 'dart:convert';
import '../screen/game_config.dart';

class NetworkService {
  static Socket? _socket;
  static bool _isConnected = false;

  // ✅ MULTIPLE listeners instead of single
  static final List<Function(Map<String, dynamic>)> _listeners = [];

  static Function(String)? onError;
  static Function()? onDisconnected;
  static String? _currentPlayerName;

  // ✅ Message queue
  static final List<Map<String, dynamic>> _pendingMessages = [];

  // ========================= CONNECT =========================
  static Future<bool> connectToServer() async {
    try {
      print("🔌 Connecting to ${GameConfig.SERVER_IP}:${GameConfig.SERVER_PORT}");
      _socket = await Socket.connect(GameConfig.SERVER_IP, GameConfig.SERVER_PORT);
      _isConnected = true;
      print("✅ Connected to server");

      _socket!.listen(
            (List<int> data) {
          String message = utf8.decode(data);
          print("📨 Raw: $message");
          _handleServerMessage(message);
        },
        onError: (error) {
          print("❌ Socket error: $error");
          onError?.call(error.toString());
          _isConnected = false;
        },
        onDone: () {
          print("🔌 Server disconnected");
          onDisconnected?.call();
          _isConnected = false;
        },
      );

      return true;
    } catch (e) {
      print("❌ Failed to connect: $e");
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

        print("📨 Parsing: $msg");
        Map<String, dynamic> data = jsonDecode(msg);
        print("✅ Type: ${data['type']}");

        // ✅ If no listeners → queue
        if (_listeners.isEmpty) {
          _pendingMessages.add(data);
          print("📦 Queued: ${data['type']}");
        } else {
          // ✅ Send to ALL listeners
          for (var listener in _listeners) {
            listener(data);
          }
        }
      }
    } catch (e) {
      print("❌ Parse error: $e");
    }
  }

  // ========================= LISTENER MANAGEMENT =========================
  static void addListener(Function(Map<String, dynamic>) listener) {
    _listeners.add(listener);
    print("➕ Listener added. Total: ${_listeners.length}");

    // ✅ Deliver pending messages immediately
    if (_pendingMessages.isNotEmpty) {
      print("📦 Delivering pending messages...");
      for (var msg in _pendingMessages) {
        listener(msg);
      }
    }
  }

  static void removeListener(Function(Map<String, dynamic>) listener) {
    _listeners.remove(listener);
    print("➖ Listener removed. Total: ${_listeners.length}");
  }

  // ========================= SEND METHODS =========================
  static void sendMessage(Map<String, dynamic> message) {
    if (_socket != null && _isConnected) {
      String jsonMessage = jsonEncode(message);
      _socket!.write("$jsonMessage\n");
      print("📤 Sent: ${message['type']}");
    } else {
      print("⚠️ Cannot send: Not connected");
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
    _listeners.clear(); // ✅ important

    print("🔌 Disconnected");
  }

  // ========================= GETTERS =========================
  static bool get isConnected => _isConnected;
  static String? get currentPlayerName => _currentPlayerName;
}