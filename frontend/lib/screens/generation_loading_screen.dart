import 'dart:ui';
import 'dart:math' as math;
import 'package:flutter/material.dart';

class StageInfo {
  final String text;
  final double progress;
  final Duration duration;

  const StageInfo({
    required this.text,
    required this.progress,
    required this.duration,
  });
}

class Particle {
  double angle;
  double radius;
  double speed;
  double size;
  double opacity;
  Color color;

  Particle({
    required this.angle,
    required this.radius,
    required this.speed,
    required this.size,
    required this.opacity,
    required this.color,
  });
}

class GenerationLoadingScreen extends StatefulWidget {
  final Future<bool> generateFuture;

  const GenerationLoadingScreen({
    super.key,
    required this.generateFuture,
  });

  @override
  State<GenerationLoadingScreen> createState() => _GenerationLoadingScreenState();
}

class _GenerationLoadingScreenState extends State<GenerationLoadingScreen> with TickerProviderStateMixin {
  late AnimationController _progressController;
  late AnimationController _pulseController;
  late AnimationController _particleController;
  late AnimationController _floatController;
  late Animation<double> _pulseAnimation;

  final List<Particle> _particles = [];

  final List<StageInfo> _stages = [
    const StageInfo(text: 'Receiving Sketch...', progress: 0.10, duration: Duration(milliseconds: 2000)),
    const StageInfo(text: 'Uploading Sketch...', progress: 0.25, duration: Duration(milliseconds: 2500)),
    const StageInfo(text: 'Initializing AI Model...', progress: 0.40, duration: Duration(milliseconds: 2500)),
    const StageInfo(text: 'Processing Sketch with ControlNet...', progress: 0.60, duration: Duration(milliseconds: 3000)),
    const StageInfo(text: 'Stable Diffusion is Creating Artwork...', progress: 0.80, duration: Duration(milliseconds: 3500)),
    const StageInfo(text: 'Enhancing Details...', progress: 0.95, duration: Duration(milliseconds: 4000)),
  ];

  int _currentStageIndex = 0;
  bool _isFinished = false;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    
    // Progress Animation Controller
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    // Glow Pulse Controller
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 10.0, end: 25.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Particle Swirl Controller
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    // Floating Background Orbs Controller
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _initParticles();
    _startStageSequence();
    _listenToFuture();
  }

  void _initParticles() {
    final random = math.Random();
    for (int i = 0; i < 35; i++) {
      _particles.add(
        Particle(
          angle: random.nextDouble() * 2 * math.pi,
          radius: 75.0 + random.nextDouble() * 45.0,
          speed: 0.4 + random.nextDouble() * 1.6,
          size: 1.5 + random.nextDouble() * 3.5,
          opacity: 0.3 + random.nextDouble() * 0.7,
          color: random.nextBool() ? Colors.cyanAccent : Colors.purpleAccent,
        ),
      );
    }
  }

  void _startStageSequence() async {
    for (int i = 0; i < _stages.length; i++) {
      if (_isFinished) break;
      setState(() {
        _currentStageIndex = i;
      });
      
      // Animate progress smoothly to the stage's target progress
      await _progressController.animateTo(
        _stages[i].progress,
        duration: _stages[i].duration,
        curve: Curves.easeOutCubic,
      );
    }

    if (!_isFinished && mounted) {
      _loopLastStage();
    }
  }

  void _loopLastStage() async {
    while (!_isFinished && mounted) {
      await _progressController.animateTo(
        0.98,
        duration: const Duration(milliseconds: 2500),
        curve: Curves.easeInOut,
      );
      if (_isFinished || !mounted) break;
      await _progressController.animateTo(
        0.95,
        duration: const Duration(milliseconds: 2500),
        curve: Curves.easeInOut,
      );
    }
  }

  void _listenToFuture() async {
    try {
      final success = await widget.generateFuture;
      if (mounted) {
        _onGenerationFinished(success);
      }
    } catch (e) {
      if (mounted) {
        _onGenerationFinished(false);
      }
    }
  }

  void _onGenerationFinished(bool success) async {
    if (_isFinished) return;
    
    setState(() {
      _isFinished = true;
      _isSuccess = success;
    });

    if (success) {
      _progressController.stop();
      // Fast transition to 100%
      await _progressController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );

      if (mounted) {
        // Let user see green checkmark and "Generation Complete"
        await Future.delayed(const Duration(milliseconds: 1600));
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      }
    } else {
      if (mounted) {
        Navigator.of(context).pop(false);
      }
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    _pulseController.dispose();
    _particleController.dispose();
    _floatController.dispose();
    super.dispose();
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

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 15,
                spreadRadius: 3,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final stageText = _isFinished && _isSuccess ? 'Generation Complete' : _stages[_currentStageIndex].text;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF070B14),
        body: Stack(
          children: [
            // Dark futuristic gradient background
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF070B14),
                    Color(0xFF0E1324),
                    Color(0xFF070B14),
                  ],
                ),
              ),
            ),

            // Orbiting / floating background neon orbs
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                return Stack(
                  children: [
                    _buildFloatingOrb(
                      color: const Color(0xFF45F3FF).withValues(alpha: 0.1),
                      size: 260,
                      x: size.width * 0.15 + math.sin(_floatController.value * 2 * math.pi) * 50,
                      y: size.height * 0.2 + math.cos(_floatController.value * 2 * math.pi) * 35,
                    ),
                    _buildFloatingOrb(
                      color: const Color(0xFFFF007F).withValues(alpha: 0.08),
                      size: 280,
                      x: size.width * 0.85 + math.cos(_floatController.value * 2 * math.pi) * 45,
                      y: size.height * 0.7 + math.sin(_floatController.value * 2 * math.pi) * 60,
                    ),
                  ],
                );
              },
            ),

            // Backdrop filter for heavy background blur
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 35, sigmaY: 35),
              child: Container(
                color: Colors.transparent,
              ),
            ),

            // Center Content
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: _buildGlassCard(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Glow pulsing center icon with orbiting particles
                      SizedBox(
                        width: 220,
                        height: 220,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Orbital particles
                            AnimatedBuilder(
                              animation: _particleController,
                              builder: (context, child) {
                                return CustomPaint(
                                  size: const Size(220, 220),
                                  painter: ParticlePainter(
                                    particles: _particles,
                                    animationValue: _particleController.value,
                                  ),
                                );
                              },
                            ),
                            
                            // Center Glowing Pulsing Ring
                            AnimatedBuilder(
                              animation: _pulseAnimation,
                              builder: (context, child) {
                                return Container(
                                  width: 110,
                                  height: 110,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFF0F172A),
                                    border: Border.all(
                                      color: _isFinished && _isSuccess ? Colors.greenAccent : Colors.cyanAccent,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _isFinished && _isSuccess 
                                            ? Colors.greenAccent.withValues(alpha: 0.5) 
                                            : Colors.cyanAccent.withValues(alpha: 0.4),
                                        blurRadius: _pulseAnimation.value,
                                        spreadRadius: _pulseAnimation.value * 0.1,
                                      ),
                                      BoxShadow(
                                        color: _isFinished && _isSuccess 
                                            ? Colors.greenAccent.withValues(alpha: 0.2) 
                                            : Colors.purpleAccent.withValues(alpha: 0.3),
                                        blurRadius: _pulseAnimation.value * 1.5,
                                        spreadRadius: _pulseAnimation.value * 0.05,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 400),
                                      child: _isFinished && _isSuccess
                                          ? const Icon(
                                              Icons.check_circle_rounded,
                                              key: ValueKey('check'),
                                              color: Colors.greenAccent,
                                              size: 65,
                                            )
                                          : const Icon(
                                              Icons.auto_awesome_rounded,
                                              key: ValueKey('ai'),
                                              color: Colors.white,
                                              size: 45,
                                            ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Timed Stage Text with sliding/fading transition
                      SizedBox(
                        height: 56,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 500),
                          transitionBuilder: (Widget child, Animation<double> animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.0, 0.15),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            stageText,
                            key: ValueKey<String>(stageText),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: _isFinished && _isSuccess ? Colors.greenAccent : Colors.white,
                              letterSpacing: 0.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Glowing Rounded Progress Bar
                      AnimatedBuilder(
                        animation: _progressController,
                        builder: (context, child) {
                          final currentProgressVal = _progressController.value;
                          final pctText = '${(currentProgressVal * 100).toInt()}%';
                          
                          return Column(
                            children: [
                              Container(
                                height: 10,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Stack(
                                  children: [
                                    FractionallySizedBox(
                                      widthFactor: currentProgressVal,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(5),
                                          gradient: LinearGradient(
                                            colors: _isFinished && _isSuccess
                                                ? [Colors.greenAccent, const Color(0xFF00FF87)]
                                                : [Colors.cyanAccent, Colors.purpleAccent],
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _isFinished && _isSuccess
                                                  ? Colors.greenAccent.withValues(alpha: 0.6)
                                                  : Colors.cyanAccent.withValues(alpha: 0.5),
                                              blurRadius: 8,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                pctText,
                                style: TextStyle(
                                  color: _isFinished && _isSuccess ? Colors.greenAccent : Colors.cyanAccent,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 32),

                      // Estimated Time Label
                      const Text(
                        'Usually takes 15–30 seconds.',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),

                      // Don't close warning message
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orangeAccent,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            "Please don't close the app while generating your artwork.",
                            style: TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double animationValue;

  ParticlePainter({required this.particles, required this.animationValue});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..style = PaintingStyle.fill;

    for (var particle in particles) {
      final currentAngle = particle.angle + (animationValue * 2 * math.pi * particle.speed * 0.08);
      final offset = Offset(
        center.dx + math.cos(currentAngle) * particle.radius,
        center.dy + math.sin(currentAngle) * particle.radius,
      );

      paint.color = particle.color.withValues(alpha: particle.opacity);
      canvas.drawCircle(offset, particle.size, paint);
      
      paint.color = particle.color.withValues(alpha: particle.opacity * 0.3);
      canvas.drawCircle(offset, particle.size * 2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant ParticlePainter oldDelegate) => true;
}
