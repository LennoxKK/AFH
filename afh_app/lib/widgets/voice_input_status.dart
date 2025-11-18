// lib/widgets/voice_input_status.dart

import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';

class VoiceInputStatus extends StatelessWidget {
  final QuestionManager questionManager;

  const VoiceInputStatus({Key? key, required this.questionManager}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: questionManager.isRecordingStream,
      builder: (context, recordingSnapshot) {
        final isRecording = recordingSnapshot.data ?? false;
        
        return StreamBuilder<bool>(
          stream: questionManager.asrLoadingStream,
          builder: (context, loadingSnapshot) {
            final isLoading = loadingSnapshot.data ?? false;
            
            if (isRecording || isLoading) {
              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white,
                      Color(0xFFF8F9FA),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isRecording) ...[
                      // Animated voice visualization
                      _VoiceVisualization(),
                      SizedBox(height: 32),
                      Text(
                        'Listening...',
                        style: TextStyle(
                          color: Color(0xFF1A73E8),
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Speak your answer clearly',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      SizedBox(height: 16),
                      _PulseDot(),
                    ] else if (isLoading) ...[
                      _ProcessingAnimation(),
                      SizedBox(height: 24),
                      Text(
                        'Processing your voice',
                        style: TextStyle(
                          color: Color(0xFF1A73E8),
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Converting speech to text...',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }
            return SizedBox.shrink();
          },
        );
      },
    );
  }
}

class _VoiceVisualization extends StatefulWidget {
  @override
  State<_VoiceVisualization> createState() => _VoiceVisualizationState();
}

class _VoiceVisualizationState extends State<_VoiceVisualization>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<Animation<double>> _barAnimations;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    // Create animations for 5 bars with different delays
    _barAnimations = List.generate(5, (index) {
      return TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(begin: 0.2, end: 1.0)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 1,
        ),
        TweenSequenceItem(
          tween: Tween<double>(begin: 1.0, end: 0.2)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 1,
        ),
      ]).animate(CurvedAnimation(
        parent: _controller,
        curve: Interval(
          (index * 0.1),
          1.0,
          curve: Curves.easeInOut,
        ),
      ));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color(0xFF1A73E8).withOpacity(0.1),
            Color(0xFF1A73E8).withOpacity(0.05),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer ripple effect
          _RippleEffect(),
          // Voice bars around the circle
          ...List.generate(5, (index) {
            return Positioned(
              child: AnimatedBuilder(
                animation: _barAnimations[index],
                builder: (context, child) {
                  return Transform.rotate(
                    angle: (index * 2 * 3.14159 / 5),
                    child: Container(
                      width: 4,
                      height: 20 + (_barAnimations[index].value * 30),
                      decoration: BoxDecoration(
                        color: Color(0xFF1A73E8),
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFF1A73E8),
                            Color(0xFF4285F4),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          }),
          // Center microphone icon
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF1A73E8),
              boxShadow: [
                BoxShadow(
                  color: Color(0xFF1A73E8).withOpacity(0.3),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.mic,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _RippleEffect extends StatefulWidget {
  @override
  State<_RippleEffect> createState() => _RippleEffectState();
}

class _RippleEffectState extends State<_RippleEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // First ripple
            _buildRipple(0.0),
            // Second ripple with delay
            _buildRipple(0.3),
            // Third ripple with more delay
            _buildRipple(0.6),
          ],
        );
      },
    );
  }

  Widget _buildRipple(double delay) {
    final animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay,
        1.0,
        curve: Curves.easeOut,
      ),
    ));

    return ScaleTransition(
      scale: animation,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: Color(0xFF1A73E8).withOpacity(1.0 - animation.value),
            width: 2.0,
          ),
        ),
      ),
    );
  }
}

class _ProcessingAnimation extends StatefulWidget {
  @override
  State<_ProcessingAnimation> createState() => _ProcessingAnimationState();
}

class _ProcessingAnimationState extends State<_ProcessingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer rotating circle
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Transform.rotate(
                angle: _controller.value * 2 * 3.14159,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Color(0xFF1A73E8).withOpacity(0.3),
                      width: 3,
                    ),
                  ),
                  child: CustomPaint(
                    painter: _CircleProgressPainter(
                      progress: _controller.value,
                      color: Color(0xFF1A73E8),
                    ),
                  ),
                ),
              );
            },
          ),
          // Center icon
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF1A73E8),
            ),
            child: Icon(
              Icons.auto_awesome,
              color: Colors.white,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleProgressPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CircleProgressPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;

    // Draw progress arc
    final sweepAngle = 2 * 3.14159 * 0.7; // 70% of circle
    final startAngle = -3.14159 / 2 + progress * 2 * 3.14159;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _PulseDot extends StatefulWidget {
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF34A853).withOpacity(0.8 + _controller.value * 0.2),
            boxShadow: [
              BoxShadow(
                color: Color(0xFF34A853).withOpacity(0.3),
                blurRadius: 8,
                spreadRadius: _controller.value * 2,
              ),
            ],
          ),
        );
      },
    );
  }
}