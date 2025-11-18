// lib/screens/yoruba_questions_loading_screen.dart

import 'package:flutter/material.dart';
import '../models/yoruba_questions.dart';
import '../managers/questions_manager.dart';
import '../widgets/api_status_banner.dart';
import '../widgets/voice_input_status.dart';
import '../widgets/question_display.dart';
import '../widgets/control_bar.dart';
import '../widgets/app_bar_actions.dart';

class YorubaQuestionScreen extends StatefulWidget {
  final String diseaseName;
  final int diseaseId;

  const YorubaQuestionScreen({
    Key? key,
    required this.diseaseName,
    required this.diseaseId,
  }) : super(key: key);

  @override
  State<YorubaQuestionScreen> createState() => _YorubaQuestionScreenState();
}

class _YorubaQuestionScreenState extends State<YorubaQuestionScreen> {
  late QuestionManager _questionManager;
  
  @override
  void initState() {
    super.initState();
    _questionManager = QuestionManager(yorubaQuestionsList);
    _questionManager.initialize();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8F9FA),
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        '${widget.diseaseName} Survey - Yoruba',
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
      ),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0,
      actions: [
        AppBarActions(questionManager: _questionManager),
      ],
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        _QuestionNavigator(questionManager: _questionManager),
        _CompactProgressBar(questionManager: _questionManager),
        Expanded(child: _QuestionContent(questionManager: _questionManager)),
      ],
    );
  }
  
  @override
  void dispose() {
    _questionManager.dispose();
    super.dispose();
  }
}

// Question Navigator with numbered circles
class _QuestionNavigator extends StatelessWidget {
  final QuestionManager questionManager;

  const _QuestionNavigator({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: StreamBuilder<YorubaQuestion>(
        stream: questionManager.currentQuestionStream,
        builder: (context, snapshot) {
          final totalQuestions = yorubaQuestionsList.length;
          final currentQuestion = snapshot.data;
          final currentIndex = currentQuestion != null 
              ? yorubaQuestionsList.indexWhere((q) => q.id == currentQuestion.id)
              : 0;
          
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: List.generate(totalQuestions, (index) {
                final isAnswered = _isQuestionAnswered(index);
                final isCurrent = index == currentIndex;
                
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: _QuestionCircle(
                    number: index + 1,
                    isAnswered: isAnswered,
                    isCurrent: isCurrent,
                    onTap: () => _navigateToQuestion(index),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }

  bool _isQuestionAnswered(int index) {
    // You'll need to implement this based on your question manager's answer tracking
    // For now, returning false - update based on your implementation
    return false;
  }

  void _navigateToQuestion(int index) {
    // Navigate without stopping audio
    final currentQuestion = questionManager.currentQuestion;
    final currentIndex = currentQuestion != null 
        ? yorubaQuestionsList.indexWhere((q) => q.id == currentQuestion.id)
        : 0;
    
    final diff = index - currentIndex;
    if (diff > 0) {
      for (int i = 0; i < diff; i++) {
        questionManager.nextQuestion();
      }
    } else if (diff < 0) {
      for (int i = 0; i < -diff; i++) {
        questionManager.previousQuestion();
      }
    }
  }
}

class _QuestionCircle extends StatelessWidget {
  final int number;
  final bool isAnswered;
  final bool isCurrent;
  final VoidCallback onTap;

  const _QuestionCircle({
    required this.number,
    required this.isAnswered,
    required this.isCurrent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isAnswered ? Color(0xFF34A853) : (isCurrent ? Color(0xFF1A73E8) : Colors.grey[300]),
          border: Border.all(
            color: isCurrent ? Color(0xFF1A73E8) : Colors.transparent,
            width: 2,
          ),
        ),
        child: Center(
          child: isAnswered
              ? Icon(Icons.check, color: Colors.white, size: 16)
              : Text(
                  '$number',
                  style: TextStyle(
                    color: isCurrent ? Colors.white : Colors.grey[700],
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}

// Compact Progress Bar
class _CompactProgressBar extends StatelessWidget {
  final QuestionManager questionManager;

  const _CompactProgressBar({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<YorubaQuestion>(
      stream: questionManager.currentQuestionStream,
      builder: (context, snapshot) {
        final currentQuestion = snapshot.data;
        final totalQuestions = yorubaQuestionsList.length;
        final currentIndex = currentQuestion != null 
            ? yorubaQuestionsList.indexWhere((q) => q.id == currentQuestion.id) + 1
            : 1;
        final progress = totalQuestions > 0 ? currentIndex / totalQuestions : 0.0;

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Text(
                'Q$currentIndex/$totalQuestions',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey[700]),
              ),
              SizedBox(width: 12),
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A73E8)),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: 12),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1A73E8)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Question Content
class _QuestionContent extends StatelessWidget {
  final QuestionManager questionManager;

  const _QuestionContent({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Expanded(child: _QuestionDisplay(questionManager: questionManager)),
            _BottomControls(questionManager: questionManager),
          ],
        ),
        _CircularRecordingButton(questionManager: questionManager),
      ],
    );
  }
}

// Question Display
class _QuestionDisplay extends StatelessWidget {
  final QuestionManager questionManager;

  const _QuestionDisplay({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<YorubaQuestion>(
      stream: questionManager.currentQuestionStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return Center(child: CircularProgressIndicator());
        
        final question = snapshot.data!;
        
        return Container(
          color: Color(0xFFF8F9FA),
          child: ListView(
            padding: EdgeInsets.all(16),
            children: [
              _buildRecordingStatus(),
              SizedBox(height: 16),
              _buildQuestionText(question.questionText),
              SizedBox(height: 12),
              _buildUserAnswer(),
              SizedBox(height: 16),
              ..._buildOptions(question.options),
              SizedBox(height: 80), // Space for floating button
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecordingStatus() {
    return StreamBuilder<bool>(
      stream: questionManager.isRecordingStream,
      builder: (context, recordingSnapshot) {
        return StreamBuilder<bool>(
          stream: questionManager.asrLoadingStream,
          builder: (context, loadingSnapshot) {
            if (recordingSnapshot.data == true) {
              return Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                ),
                child: Row(
                  children: [
                    Icon(Icons.mic, color: Color(0xFF1A73E8), size: 20),
                    SizedBox(width: 8),
                    Text('Listening...', style: TextStyle(color: Color(0xFF1A73E8), fontWeight: FontWeight.w600)),
                  ],
                ),
              );
            } else if (loadingSnapshot.data == true) {
              return Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)],
                ),
                child: Row(
                  children: [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Processing...', style: TextStyle(fontWeight: FontWeight.w600)),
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

  Widget _buildQuestionText(String text) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.4),
        textAlign: TextAlign.left,
      ),
    );
  }

  Widget _buildUserAnswer() {
    return StreamBuilder<String>(
      stream: questionManager.userAnswerStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) return SizedBox.shrink();
        
        return Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color(0xFF1A73E8).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Color(0xFF1A73E8).withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.mic, color: Color(0xFF1A73E8), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You said: "${snapshot.data}"',
                  style: TextStyle(color: Color(0xFF1A73E8), fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildOptions(List<String> options) {
    return options.map((option) => Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () => questionManager.handleButtonAnswer(option),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Text(option, style: TextStyle(fontSize: 15)),
          ),
        ),
      ),
    )).toList();
  }
}

// Circular Recording Button with Radiating Waves
class _CircularRecordingButton extends StatelessWidget {
  final QuestionManager questionManager;

  const _CircularRecordingButton({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 16,
      bottom: 100,
      child: StreamBuilder<bool>(
        stream: questionManager.isRecordingStream,
        builder: (context, snapshot) {
          final isRecording = snapshot.data ?? false;
          
          return GestureDetector(
            onTap: () {
              if (isRecording) {
                questionManager.stopVoiceInput();
              } else {
                questionManager.startVoiceInput();
              }
            },
            child: _RecordButton(isRecording: isRecording),
          );
        },
      ),
    );
  }
}

class _RecordButton extends StatefulWidget {
  final bool isRecording;

  const _RecordButton({required this.isRecording});

  @override
  State<_RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<_RecordButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    );
    if (widget.isRecording) _controller.repeat();
  }

  @override
  void didUpdateWidget(_RecordButton old) {
    super.didUpdateWidget(old);
    if (widget.isRecording && !old.isRecording) {
      _controller.repeat();
    } else if (!widget.isRecording && old.isRecording) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (widget.isRecording) ...[
          _buildWave(0.0),
          _buildWave(0.33),
          _buildWave(0.66),
        ],
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isRecording ? Color(0xFF1A73E8) : Colors.grey[400],
            boxShadow: [
              BoxShadow(
                color: (widget.isRecording ? Color(0xFF1A73E8) : Colors.grey[400]!).withOpacity(0.3),
                blurRadius: 12,
              ),
            ],
          ),
          child: Icon(Icons.mic, color: Colors.white, size: 28),
        ),
      ],
    );
  }

  Widget _buildWave(double delay) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final value = (_controller.value + delay) % 1.0;
        return Container(
          width: 64 + (value * 40),
          height: 64 + (value * 40),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Color(0xFF1A73E8).withOpacity(0.5 * (1 - value)),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

// Bottom Controls
class _BottomControls extends StatelessWidget {
  final QuestionManager questionManager;

  const _BottomControls({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: Offset(0, -2))],
      ),
      child: StreamBuilder<bool>(
        stream: questionManager.isPlayingStream,
        builder: (context, playingSnapshot) {
          return StreamBuilder<bool>(
            stream: questionManager.isLoadingStream,
            builder: (context, loadingSnapshot) {
              final isPlaying = playingSnapshot.data ?? false;
              final isLoading = loadingSnapshot.data ?? false;

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ControlButton(
                    icon: Icons.skip_previous,
                    onPressed: questionManager.previousQuestion,
                  ),
                  isLoading
                      ? SizedBox(width: 48, height: 48, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                      : _ControlButton(
                          icon: isPlaying ? Icons.stop : Icons.play_arrow,
                          onPressed: isPlaying ? questionManager.stop : questionManager.replayCurrentQuestion,
                          isPrimary: true,
                        ),
                  _ControlButton(
                    icon: Icons.skip_next,
                    onPressed: questionManager.nextQuestion,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _ControlButton({
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isPrimary ? Color(0xFF1A73E8) : Colors.grey[200],
      ),
      child: IconButton(
        icon: Icon(icon, color: isPrimary ? Colors.white : Colors.grey[700]),
        onPressed: onPressed,
      ),
    );
  }
}