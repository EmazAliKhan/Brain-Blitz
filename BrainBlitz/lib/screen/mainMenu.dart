import 'package:flutter/material.dart';
import 'joinGame.dart';
import 'game_config.dart';

class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Add bottom padding to prevent overflow
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF040914),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.only(
              left: 24.0,
              right: 24.0,
              top: 20.0,
              bottom: bottomPadding + 10,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildHeader(context),

                const SizedBox(height: 40),

                _buildMenuCard(
                  title: "Single Player",
                  subtitle: "Sharpen your wits",
                  icon: Icons.person_outline,
                  bgIcon: Icons.psychology,
                  onTap: () {
                    // Navigate to Join Game Screen with SINGLE PLAYER mode
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const JoinGameScreen(gameMode: 'single'),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 16),

                _buildMenuCard(
                  title: "Multiplayer",
                  subtitle: "Global Blitz Battles",
                  icon: Icons.public,
                  bgIcon: Icons.groups,
                  onTap: () {
                    // Navigate to Join Game Screen with MULTIPLAYER mode
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const JoinGameScreen(gameMode: 'multi'),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      children: [
        Text(
          'BRAIN\nBLITZ',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: MediaQuery.of(context).size.height * 0.07,
            height: 0.9,
            fontWeight: FontWeight.w900,
            color: const Color(0xFFA1F1F6),
            shadows: [
              Shadow(
                blurRadius: 20,
                color: const Color(0xFFA1F1F6).withOpacity(0.5),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        Container(
          width: 180,
          height: 2,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.transparent, Colors.purpleAccent, Colors.transparent],
            ),
          ),
        ),

        const SizedBox(height: 15),

        const Text(
          "Think Fast. Win Faster.",
          style: TextStyle(
            fontSize: 16,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }

  Widget _buildMenuCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required IconData bgIcon,
    required VoidCallback onTap,
  }) {
    return StatefulBuilder(
      builder: (context, setState) {
        bool isPressed = false;

        return GestureDetector(
          onTapDown: (_) {
            setState(() {
              isPressed = true;
            });
          },
          onTapUp: (_) {
            setState(() {
              isPressed = false;
            });
            onTap();
          },
          onTapCancel: () {
            setState(() {
              isPressed = false;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 120,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              // When pressed: Show gradient, otherwise dark navy
              gradient: isPressed
                  ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF9BFFFF), Color(0xFF00E5FF)],
              )
                  : null,
              color: isPressed ? null : const Color(0xFF161B2E),
              boxShadow: isPressed
                  ? [
                BoxShadow(
                  color: const Color(0xFF00E5FF).withOpacity(0.4),
                  blurRadius: 15,
                  offset: const Offset(0, 0),
                ),
              ]
                  : [
                BoxShadow(
                  color: Colors.purple.withOpacity(0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Background Large Faded Icon
                Positioned(
                  right: -10,
                  bottom: -10,
                  child: Icon(
                    bgIcon,
                    size: 100,
                    color: isPressed
                        ? Colors.black.withOpacity(0.1)
                        : Colors.purple.withOpacity(0.15),
                  ),
                ),
                // Content
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        color: isPressed ? Colors.black : Colors.purpleAccent,
                        size: 26,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isPressed ? Colors.black : Colors.white,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: isPressed ? Colors.black54 : Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}