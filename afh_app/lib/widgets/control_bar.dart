// lib/widgets/control_bar.dart

import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';

class ControlBar extends StatelessWidget {
  final QuestionManager questionManager;

  const ControlBar({Key? key, required this.questionManager}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Floating microphone button - positioned absolutely
        _FloatingMicrophoneButton(questionManager: questionManager),
        
        // Main control bar content
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: Colors.grey[300]!)),
          ),
          child: _buildPlaybackControls(),
        ),
      ],
    );
  }

  Widget _buildPlaybackControls() {
    return StreamBuilder<bool>(
      stream: questionManager.isLoadingStream,
      initialData: false,
      builder: (context, loadingSnapshot) {
        return StreamBuilder<bool>(
          stream: questionManager.isPlayingStream,
          initialData: false,
          builder: (context, playingSnapshot) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(Icons.skip_previous),
                  onPressed: questionManager.previousQuestion,
                ),
                loadingSnapshot.data! 
                    ? CircularProgressIndicator()
                    : IconButton(
                        icon: Icon(playingSnapshot.data! 
                            ? Icons.stop 
                            : Icons.play_arrow),
                        onPressed: questionManager.isApiHealthy
                            ? (playingSnapshot.data!
                                ? questionManager.stop
                                : questionManager.replayCurrentQuestion)
                            : null,
                      ),
                IconButton(
                  icon: Icon(Icons.skip_next),
                  onPressed: questionManager.nextQuestion,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _FloatingMicrophoneButton extends StatefulWidget {
  final QuestionManager questionManager;

  const _FloatingMicrophoneButton({required this.questionManager});

  @override
  State<_FloatingMicrophoneButton> createState() => _FloatingMicrophoneButtonState();
}

class _FloatingMicrophoneButtonState extends State<_FloatingMicrophoneButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _positionController;
  late Animation<double> _verticalPosition;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  bool _isPlaying = false;
  bool _isRecording = false;

  @override
  void initState() {
    super.initState();
    
    _positionController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );

    // Vertical position: top (80) to bottom (MediaQuery height - 150)
    _verticalPosition = Tween<double>(
      begin: 80.0, // Top position
      end: 300.0,  // Bottom position - adjust based on your layout
    ).animate(CurvedAnimation(
      parent: _positionController,
      curve: Curves.easeInOutBack,
    ));

    // Scale animation
    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _positionController,
      curve: Curves.easeInOut,
    ));

    // Opacity animation
    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _positionController,
      curve: Curves.easeInOut,
    ));

    // Listen to TTS state changes
    widget.questionManager.isPlayingStream.listen((isPlaying) {
      if (mounted) {
        setState(() {
          _isPlaying = isPlaying;
        });
        _animatePosition();
      }
    });

    // Listen to recording state changes
    widget.questionManager.isRecordingStream.listen((isRecording) {
      if (mounted) {
        setState(() {
          _isRecording = isRecording;
        });
      }
    });

    // Start in visible position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _positionController.forward();
    });
  }

  void _animatePosition() {
    if (_isPlaying) {
      // Move to top when TTS is playing
      _positionController.reverse();
    } else {
      // Move to bottom when TTS is done
      _positionController.forward();
    }
  }

  @override
  void dispose() {
    _positionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: widget.questionManager.isProcessingAnswerStream,
      initialData: false,
      builder: (context, processingSnapshot) {
        final isProcessing = processingSnapshot.data!;

        return AnimatedBuilder(
          animation: _positionController,
          builder: (context, child) {
            return Positioned(
              right: 20,
              top: _verticalPosition.value,
              child: Transform.scale(
                scale: _scaleAnimation.value,
                child: Opacity(
                  opacity: _opacityAnimation.value,
                  child: _MicrophoneButton(
                    isRecording: _isRecording,
                    isProcessing: isProcessing,
                    onPressed: () {
                      if (_isRecording) {
                        widget.questionManager.stopVoiceInput();
                      } else {
                        widget.questionManager.startVoiceInput();
                      }
                    },
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MicrophoneButton extends StatefulWidget {
  final bool isRecording;
  final bool isProcessing;
  final VoidCallback onPressed;

  const _MicrophoneButton({
    required this.isRecording,
    required this.isProcessing,
    required this.onPressed,
  });

  @override
  State<_MicrophoneButton> createState() => _MicrophoneButtonState();
}

class _MicrophoneButtonState extends State<_MicrophoneButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    if (widget.isRecording) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_MicrophoneButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    if (widget.isRecording && !oldWidget.isRecording) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isRecording && oldWidget.isRecording) {
      _pulseController.stop();
      _pulseController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Transform.scale(
          scale: widget.isRecording ? _pulseAnimation.value : 1.0,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.isRecording ? Color(0xFFEA4335) : Color(0xFF1A73E8),
              boxShadow: [
                BoxShadow(
                  color: (widget.isRecording ? Color(0xFFEA4335) : Color(0xFF1A73E8))
                      .withOpacity(0.4),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: widget.isProcessing ? null : widget.onPressed,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Pulsing rings when recording
                    if (widget.isRecording) ...[
                      _PulseRing(delay: 0.0),
                      _PulseRing(delay: 0.3),
                      _PulseRing(delay: 0.6),
                    ],
                    
                    // Microphone icon or processing indicator
                    if (widget.isProcessing)
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    else
                      Icon(
                        widget.isRecording ? Icons.stop : Icons.mic,
                        color: Colors.white,
                        size: 24,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PulseRing extends StatefulWidget {
  final double delay;

  const _PulseRing({required this.delay});

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 2000),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.8,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.6,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    // Start animation with delay
    Future.delayed(Duration(milliseconds: (widget.delay * 600).toInt()), () {
      if (mounted) {
        _controller.repeat();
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Color(0xFFEA4335).withOpacity(_opacityAnimation.value),
              width: 2.0,
            ),
          ),
          transform: Matrix4.identity()..scale(_scaleAnimation.value),
        );
      },
    );
  }
}