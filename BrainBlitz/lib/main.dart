import 'package:flutter/material.dart';
import 'screen/splashScreen.dart';
import 'screen/mainMenu.dart';
import 'screen/joinGame.dart';
import 'screen/waitingLobby.dart';
import 'screen/gamePlay.dart';
import 'screen/resultScreen.dart';
import 'screen/winnerScreen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Brain Blitz',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFA1F1F6),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF040914),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const BrainBlitzSplash(),
        '/menu': (context) => const MainMenuScreen(),
        '/join': (context) => const JoinGameScreen(gameMode: 'multi'),
        '/lobby': (context) => const WaitingLobbyScreen(),
        '/game': (context) => const GameplayScreen(),
        '/results': (context) => const RoundResultsScreen(
          isCorrect: false,
          isTimeOut: false,
          timeLeft: 0,
          score: 0,
          playerName: '',
          totalPlayers: 5,
        ),
        '/winner': (context) => const WinnerScreen(
          playerName: '',
          score: 0,
          totalPlayers: 5,
        ),
      },
      onUnknownRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const BrainBlitzSplash(),
        );
      },
    );
  }
}