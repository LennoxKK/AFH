Hello, so let's do some improvements in the code existing: I will lay down some three rules that you are going to follow so that we are able to achieve our goal.
1. You should always deal with the problem at hand and leave alone other things - if you can give suggestions then give at the end but not alternative codes which will just clutter the output.
2. When I give you a file of code and it has imported code from other files then it reaches a time when you want to edit the other file please ask for the particular file so that i can give it for you to edit it, THIS IS KEY, YOU SHOULD ALWAYS ASK FOR ANY FILE THAT IS LINKED TO THE CURRENT CODE AND THAT NEEDS TO BE EDITED SO WE SOLVE THE PROBLEM FULLY, REMEMBER TO BE SPECIFIC.
3. Always look at solving the problem at hand alone aso that you do not bring other problems which are unnecessary, if you want to bring something totally new please ask with an explanation.
4. Always give responsese step by step with explanation of the plroblem and where you have made the changes. Do not just start giving code without explaining where you are editng and which area had the problem.
5. Let the code that you give to be optimized with errors well handled and good debuging such that it does not break at any moment and make it maintainable. 
6. Ensure that there is effecience and top notch speed and optimized storage. That is you have to adapt to the fastest methods.
7. For frontend codes ensure there is a common theme accross all components and always you should ask for the theme color to be used.
8. Endpoints should always be put in a common file so do not harcode them or just put them anywhere.
9. Do not do anything when you do not have enough information, do not give immediate fix when you have not yet been given what you have asked for.
10. IT IS NOT GUESSING, WE NEED TO FIX IN THE SHORTEST TIME POSSIBLE, GUESSING WASTES TIME.
11. ALWAYS PUT THE THEME OF THE PROJECT IN A CENTRAL PLACE, OR IN A SEPERATE FILE WHERE YOU CAN JUST IMPORT AND USE IN ALL INTERFACES OF THE SAME PROJECT
12. If you are updating more than two part kindly, always give the full code with proper explanations in the comments and after the code.
13. REPEATING STEP 2 FOR EMPHASIS - ALWAYS ASK FOR THE CURRENT CODE.
14. Always show what how you have understood before you requesting for permission to proceed so that you are specific in makeing improvements.
15. ALWAYS GIVE CODE THAT CAN ADAPT TO ANY CHANGES, LOOK FOR OPTIONS THAT ARE VERSETILE AND CANNOT CAUSE INCOMPATIBILITY OR BREAK WHEN IT COMES TO EDGE CASES OR OTHER IMPROVEMENTS .





Hello, let's do some more improvements today:
1. The english survey screen needs to be improved, such that we add three tabs each for the three disease and each displays the questions in the existing sequence. Like when I select Malaria it brings me the malaria survey, the same happens for heatstress and Cholera.

More details on the new english survey screen:
1. Just above the three question number circles add three tabs for malaria, cholera and heatstress.
2. The questions displayed will be for the disease selected.
3. Let the ui maintain it's professional touch and use the theme below.


Below is the code to start with.



// lib/screens/english_survey_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import '../managers/english_question_manager.dart';
import '../models/english_question.dart';

class EnglishSurveyScreen extends StatefulWidget {
  final String diseaseName;
  final int diseaseId;

  const EnglishSurveyScreen({
    Key? key,
    required this.diseaseName,
    required this.diseaseId,
  }) : super(key: key);

  @override
  State<EnglishSurveyScreen> createState() => _EnglishSurveyScreenState();
}

class _EnglishSurveyScreenState extends State<EnglishSurveyScreen> {
  late EnglishQuestionManager _questionManager;
  bool _isInitializing = true;
  String? _errorMessage;

  // Theme colors
  static const primaryColor = Color(0xFF1A73E8);
  static const primaryLight = Color(0xFF4285F4);
  static const accentColor = Color(0xFF34A853);
  static const errorColor = Color(0xFFEA4335);
  static const backgroundColor = Color(0xFFF8F9FA);

  @override
  void initState() {
    super.initState();
    _questionManager = EnglishQuestionManager();
    _initializeSurvey();
  }

  Future<void> _initializeSurvey() async {
    try {
      await _questionManager.initialize(widget.diseaseId);
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Failed to load survey: ${e.toString()}';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        '${widget.diseaseName} Survey',
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
      ),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 0,
      actions: [
        if (!_isInitializing && _errorMessage == null)
          StreamBuilder<bool>(
            stream: _questionManager.autoPlayStream,
            initialData: true,
            builder: (context, snapshot) {
              return IconButton(
                icon: Icon(snapshot.data! ? Icons.volume_up : Icons.volume_off),
                onPressed: () => _questionManager.toggleAutoPlay(),
                tooltip: snapshot.data! ? 'Auto-play ON' : 'Auto-play OFF',
              );
            },
          ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isInitializing) return _buildLoadingState();
    if (_errorMessage != null) return _buildErrorState();
    if (!_questionManager.hasQuestions) return _buildEmptyState();
    return _buildSurveyContent();
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: primaryColor),
          SizedBox(height: 16),
          Text('Loading Survey...', style: TextStyle(fontSize: 16, color: Colors.grey[700])),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text('Unable to Load Survey', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            SizedBox(height: 8),
            Text(_errorMessage!, style: TextStyle(color: Colors.grey[600]), textAlign: TextAlign.center),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _initializeSurvey,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.assignment_outlined, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text('No Questions Available', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildSurveyContent() {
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
  final EnglishQuestionManager questionManager;

  const _QuestionNavigator({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: StreamBuilder<EnglishQuestion>(
        stream: questionManager.currentQuestionStream,
        builder: (context, snapshot) {
          final totalQuestions = questionManager.totalQuestions;
          final currentIndex = questionManager.currentQuestionNumber - 1;
          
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
    final diff = index - (questionManager.currentQuestionNumber - 1);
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
  final EnglishQuestionManager questionManager;

  const _CompactProgressBar({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EnglishQuestion>(
      stream: questionManager.currentQuestionStream,
      builder: (context, snapshot) {
        final current = questionManager.currentQuestionNumber;
        final total = questionManager.totalQuestions;
        final progress = total > 0 ? current / total : 0.0;

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Text(
                'Q$current/$total',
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
  final EnglishQuestionManager questionManager;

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
  final EnglishQuestionManager questionManager;

  const _QuestionDisplay({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EnglishQuestion>(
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
  final EnglishQuestionManager questionManager;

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
  final EnglishQuestionManager questionManager;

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