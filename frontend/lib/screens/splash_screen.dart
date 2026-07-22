import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'auth_screen.dart';
import 'home_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;
  
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    
    // Glowing animation for the logo
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    
    _glowAnimation = Tween<double>(begin: 4.0, end: 20.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // Floating animation for background orbs
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Navigate to home screen after 3.5 seconds
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        final user = FirebaseAuth.instance.currentUser;
        final Widget nextScreen = user != null ? const HomeScreen() : const AuthScreen();

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 800),
            pageBuilder: (_, __, ___) => nextScreen,
            transitionsBuilder: (_, animation, __, child) {
              return FadeTransition(
                opacity: animation,
                child: child,
              );
            },
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF070B14), // Deep dark futuristic background
      body: Stack(
        children: [
          // Background Gradient base
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF070B14),
                  Color(0xFF101828),
                  Color(0xFF070B14),
                ],
              ),
            ),
          ),
          
          // AI Art Inspired Background Elements (Floating Orbs)
          AnimatedBuilder(
            animation: _floatController,
            builder: (context, child) {
              return Stack(
                children: [
                  _buildFloatingOrb(
                    color: const Color(0xFF45F3FF).withOpacity(0.12),
                    size: 250,
                    x: size.width * 0.2 + math.sin(_floatController.value * 2 * math.pi) * 60,
                    y: size.height * 0.15 + math.cos(_floatController.value * 2 * math.pi) * 40,
                  ),
                  _buildFloatingOrb(
                    color: const Color(0xFFFF007F).withOpacity(0.10),
                    size: 300,
                    x: size.width * 0.8 + math.cos(_floatController.value * 2 * math.pi) * 50,
                    y: size.height * 0.65 + math.sin(_floatController.value * 2 * math.pi) * 70,
                  ),
                  _buildFloatingOrb(
                    color: const Color(0xFF7000FF).withOpacity(0.12),
                    size: 200,
                    x: size.width * 0.3 - math.sin(_floatController.value * 2 * math.pi) * 70,
                    y: size.height * 0.85 - math.cos(_floatController.value * 2 * math.pi) * 50,
                  ),
                ],
              );
            },
          ),
          
          // Heavy glassmorphism blur over the background orbs
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
            child: Container(
              color: Colors.transparent,
            ),
          ),

          // Main Center Content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Glowing Logo Container
                AnimatedBuilder(
                  animation: _glowAnimation,
                  builder: (context, child) {
                    return Container(
                      width: 170,
                      height: 170,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF45F3FF), 
                            Color(0xFF7000FF),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF45F3FF).withOpacity(0.5),
                            blurRadius: _glowAnimation.value * 2.5,
                            spreadRadius: _glowAnimation.value * 0.8,
                          ),
                          BoxShadow(
                            color: const Color(0xFF7000FF).withOpacity(0.5),
                            blurRadius: _glowAnimation.value * 2.5,
                            spreadRadius: _glowAnimation.value * 0.8,
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Inner dark circle to make it look like a ring/app icon
                          Container(
                            width:500,
                            height: 500,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          // Icon
                          Image.asset('assets/icon bg.png',
                            width: 300,
                            height: 300,),
                          // const Icon(
                          //   Icons.auto_awesome, // Sparkle AI icon
                          //   size: 50,
                          //   color: Colors.white,
                          // ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                
                // App Name "SketchAI"
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Colors.white, Color(0xFFE2E8F0)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ).createShader(bounds),
                  child: const Text(
                    'SketchBloom AI',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                
                const SizedBox(height: 10),
                
                // Subtitle / Tagline
                Text(
                  'Your Ideas, Bloomed by AI',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withOpacity(0.6),
                    letterSpacing: 2.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingOrb({
    required Color color,
    required double size,
    required double x,
    required double y,
  }) {
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}
