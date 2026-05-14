import 'package:flutter/material.dart';
import 'mainMenu.dart'; // Changed from mainMenuScreen.dart to mainMenu.dart

class BrainBlitzSplash extends StatefulWidget {
  const BrainBlitzSplash({super.key});

  @override
  State<BrainBlitzSplash> createState() => _BrainBlitzSplashState();
}

class _BrainBlitzSplashState extends State<BrainBlitzSplash> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    // Animation to make the logo "pulse" or fade in smoothly
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();

    // Navigate to main menu after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainMenuScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF040914), // Deep Midnight Blue
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- MAIN LOGO ---
              Text(
                'BRAIN\nBLITZ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 72,
                  height: 0.85,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2,
                  color: const Color(0xFFA1F1F6), // Cyan Neon
                  shadows: [
                    // Layered shadows for the Neon Glow effect
                    Shadow(
                      blurRadius: 10.0,
                      color: const Color(0xFFA1F1F6).withOpacity(0.8),
                      offset: const Offset(0, 0),
                    ),
                    Shadow(
                      blurRadius: 30.0,
                      color: const Color(0xFFA1F1F6).withOpacity(0.4),
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // --- GRADIENT DIVIDER ---
              Container(
                width: 220,
                height: 2.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      const Color(0xFFC046FF).withOpacity(0.8), // Purple Glow
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFC046FF).withOpacity(0.5),
                      blurRadius: 8,
                      spreadRadius: 1,
                    )
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // --- TAGLINE ---
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 20,
                    letterSpacing: 0.5,
                    color: Colors.white,
                    fontFamily: 'sans-serif',
                  ),
                  children: [
                    TextSpan(text: "Think Fast. "),
                    TextSpan(
                      text: "Win Faster.",
                      style: TextStyle(
                        color: Color(0xFFD64DFF), // Vibrant Magenta/Purple
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}