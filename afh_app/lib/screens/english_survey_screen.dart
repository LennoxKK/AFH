// lib/screens/english_survey_screen.dart - FIXED: Stream initialData issue + Enhanced features

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../managers/english_question_manager.dart';
import '../models/english_question.dart';
import '../models/survey_submission.dart';
import '../theme/app_theme.dart';
import '../config/api_config.dart';
import '../screens/survey_review_screen.dart';

class EnglishSurveyScreen extends StatefulWidget {
  final int initialDiseaseId;

  const EnglishSurveyScreen({Key? key, required this.initialDiseaseId})
    : super(key: key);

  @override
  State<EnglishSurveyScreen> createState() => _EnglishSurveyScreenState();
}

class _EnglishSurveyScreenState extends State<EnglishSurveyScreen>
    with SingleTickerProviderStateMixin {
  late EnglishQuestionManager _questionManager;
  bool _isInitializing = true;
  String? _errorMessage;
  late TabController _tabController;

  // Use API constants for disease definitions
  final List<Map<String, dynamic>> _diseases = [
    {'id': API.MALARIA_DISEASE_ID, 'name': 'Malaria'},
    {'id': API.CHOLERA_DISEASE_ID, 'name': 'Cholera'},
    {'id': API.HEAT_STRESS_DISEASE_ID, 'name': 'Heatstress'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _diseases.length, vsync: this);

    final initialIndex = _getInitialTabIndex(widget.initialDiseaseId);
    _tabController.index = initialIndex;

    _questionManager = EnglishQuestionManager();
    _initializeSurvey();

    _tabController.addListener(_handleTabChange);
  }

  int _getInitialTabIndex(int diseaseId) {
    for (int i = 0; i < _diseases.length; i++) {
      if (_diseases[i]['id'] == diseaseId) {
        return i;
      }
    }
    return 0;
  }

  // ADD: Method to safely re-initialize manager when returning to screen
  Future<void> _reinitializeManager() async {
    if (_isInitializing) return;

    if (kDebugMode) {
      print('🔄 Re-initializing EnglishQuestionManager...');
    }

    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      // Dispose old manager if still alive
      if (!_questionManager.isDisposed) {
        await _questionManager.dispose();
      }

      // Create fresh manager instance
      _questionManager = EnglishQuestionManager();

      // Re-initialize with current disease
      final currentDiseaseId = _diseases[_tabController.index]['id'] as int;
      await _questionManager.initialize(currentDiseaseId);
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _extractUserFriendlyError(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    }
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) return;

    // ADD: Safety check for disposed manager
    if (_questionManager.isDisposed) {
      _reinitializeManager();
      return;
    }

    final selectedDisease = _diseases[_tabController.index];
    _loadSurveyForDisease(selectedDisease['id'] as int);
  }

  Future<void> _initializeSurvey() async {
    try {
      final initialDiseaseId = _diseases[_tabController.index]['id'] as int;
      await _questionManager.initialize(initialDiseaseId);
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage = _extractUserFriendlyError(e);
        });
      }
    }
  }

  Future<void> _loadSurveyForDisease(int diseaseId) async {
    try {
      if (!mounted) return;

      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });

      await _questionManager.initialize(diseaseId);

      if (mounted) {
        setState(() => _isInitializing = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _errorMessage =
              'Failed to load ${_getDiseaseName(diseaseId)} survey: ${_extractUserFriendlyError(e)}';
        });
      }
    }
  }

  Future<void> _navigateToReviewScreen() async {
    if (_isInitializing || _questionManager.userAnswers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please answer at least one question before reviewing.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Navigate to review screen
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => SurveyReviewScreen(
          answers: _questionManager.userAnswers,
          diseaseId: _questionManager.currentDiseaseId,
          diseaseName: _diseases[_tabController.index]['name'] as String,
          questions: _questionManager.questions,
          onSubmissionComplete: _handleSubmissionComplete,
        ),
      ),
    );

    // Handle return from review screen
    if (result == true && mounted) {
      // Submission was successful, already navigated by review screen
    }
  }

  // ADD THIS METHOD to handle navigation after successful submission
  void _handleSubmissionComplete() {
    final currentDiseaseIndex = _tabController.index;
    final nextDiseaseIndex = currentDiseaseIndex + 1;

    // Close review screen
    Navigator.of(context).pop(true);

    // Check if there are more diseases
    if (nextDiseaseIndex < _diseases.length) {
      // Navigate to next disease
      _tabController.animateTo(nextDiseaseIndex);
    } else {
      // All diseases completed - show completion message and go back
      _showAllSurveysCompletedDialog();
    }
  }

  // ADD THIS METHOD to show completion dialog
  void _showAllSurveysCompletedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.celebration, color: Colors.amber, size: 28),
            SizedBox(width: 12),
            Text(
              'All Complete!',
              style: TextStyle(
                color: AppTheme.darkGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'You have successfully completed all disease surveys.',
          style: TextStyle(color: Colors.grey[700], fontSize: 15),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back to previous screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text('Finish'),
          ),
        ],
      ),
    );
  }

  String _extractUserFriendlyError(dynamic error) {
    final errorString = error.toString();

    if (errorString.contains('Cannot add new events after calling close')) {
      return 'Survey session was interrupted. Please try again.';
    } else if (errorString.contains('No questions available')) {
      return 'Survey questions are not available at the moment.';
    } else if (errorString.contains('Unexpected null value')) {
      return 'Survey data is temporarily unavailable.';
    } else if (errorString.contains('Manager disposed')) {
      return 'Survey session expired. Please restart the survey.';
    }

    return errorString
        .replaceAll('Bad state: ', '')
        .replaceAll('Exception: ', '');
  }

  String _getDiseaseName(int diseaseId) {
    return _diseases.firstWhere((disease) => disease['id'] == diseaseId)['name']
        as String;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightGreen,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: StreamBuilder<EnglishQuestion>(
        stream: _questionManager.currentQuestionStream,
        // FIXED: Add initialData to prevent null snapshot on first build
        initialData: _questionManager.currentQuestion,
        builder: (context, snapshot) {
          // FIXED: Use currentDisease instead of snapshot for reliability
          final currentDisease = _diseases[_tabController.index];
          return Text(
            '${currentDisease['name']} Survey',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: AppTheme.darkGreen,
            ),
          );
        },
      ),
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.darkGreen,
      elevation: 0,
      bottom: _buildDiseaseTabs(),
      actions: [
        if (!_isInitializing && _errorMessage == null)
          StreamBuilder<bool>(
            stream: _questionManager.autoPlayStream,
            // FIXED: Match manager's initial state (_autoPlayEnabled = true)
            initialData: true,
            builder: (context, snapshot) {
              final isAutoPlay = snapshot.data ?? true;
              return IconButton(
                icon: Icon(
                  isAutoPlay ? Icons.volume_up : Icons.volume_off,
                  color: AppTheme.primaryGreen,
                ),
                onPressed: () => _questionManager.toggleAutoPlay(),
                tooltip: isAutoPlay ? 'Auto-play ON' : 'Auto-play OFF',
              );
            },
          ),
      ],
    );
  }

  PreferredSizeWidget _buildDiseaseTabs() {
    return PreferredSize(
      preferredSize: Size.fromHeight(48.0),
      child: Container(
        color: AppTheme.lightGreen,
        child: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryGreen,
          unselectedLabelColor: Colors.grey[600],
          indicatorColor: AppTheme.primaryGreen,
          indicatorWeight: 3.0,
          labelStyle: TextStyle(fontWeight: FontWeight.w600),
          tabs: _diseases.map((disease) {
            return Tab(text: disease['name'] as String);
          }).toList(),
        ),
      ),
    );
  }

  // FIXED: Auto-reinitialize manager if disposed, instead of showing error
  Widget _buildBody() {
    // Check if manager is disposed and trigger re-initialization
    if (_questionManager.isDisposed && !_isInitializing) {
      _reinitializeManager();
    }

    // Show loading state during re-initialization
    if (_questionManager.isDisposed || _isInitializing) {
      return _buildLoadingState();
    }

    if (_errorMessage != null) return _buildErrorState();
    if (!_questionManager.hasQuestions) return _buildEmptyState();
    return _buildSurveyContent();
  }

  Widget _buildLoadingState() {
    final currentDisease = _diseases[_tabController.index];
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppTheme.primaryGreen),
          SizedBox(height: 16),
          Text(
            'Loading ${currentDisease['name']} Survey...',
            style: TextStyle(fontSize: 16, color: AppTheme.darkGreen),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    final currentDisease = _diseases[_tabController.index];
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'Unable to Load ${currentDisease['name']} Survey',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkGreen,
              ),
            ),
            SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () =>
                  _loadSurveyForDisease(currentDisease['id'] as int),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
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
          Text(
            'No Questions Available',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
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
    _tabController.dispose();
    // ADD: Safety check before disposing manager
    if (!_questionManager.isDisposed) {
      _questionManager.dispose();
    }
    super.dispose();
  }
}

class _QuestionNavigator extends StatelessWidget {
  final EnglishQuestionManager questionManager;

  const _QuestionNavigator({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: StreamBuilder<EnglishQuestion>(
        stream: questionManager.currentQuestionStream,
        // FIXED: Provide initial data to avoid loading flash on first build
        initialData: questionManager.currentQuestion,
        builder: (context, snapshot) {
          // FIXED: Use manager's questions list directly for reliability
          final allQuestions = questionManager.questions;
          final totalQuestions = allQuestions.length;

          // FIXED: Get current index from manager property instead of searching
          final currentIndex = questionManager.currentQuestionNumber - 1;

          return LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;

              if (totalQuestions == 0) return SizedBox();

              // ENHANCED: Dynamic sizing - Adapted from Yoruba screen
              final maxCircleSize = 36.0;
              final minCircleSize = 28.0;
              final minSpacing = 4.0;

              // Account for container padding and safe margins
              final safeAvailableWidth = availableWidth - 8.0;

              // Calculate optimal circle size
              final totalRequiredSpacing = minSpacing * (totalQuestions - 1);
              final availableForCircles =
                  safeAvailableWidth - totalRequiredSpacing;
              final calculatedCircleSize = availableForCircles / totalQuestions;

              // Constrain circle size between min and max
              final circleSize = calculatedCircleSize.clamp(
                minCircleSize,
                maxCircleSize,
              );

              // Calculate total width used by circles and spacing
              final totalUsedWidth =
                  (circleSize * totalQuestions) +
                  (minSpacing * (totalQuestions - 1));

              // If circles are too big, scale them down
              final finalCircleSize = totalUsedWidth <= safeAvailableWidth
                  ? circleSize
                  : (safeAvailableWidth - totalRequiredSpacing) /
                        totalQuestions;

              return Container(
                padding: EdgeInsets.symmetric(horizontal: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(totalQuestions, (index) {
                    final isAnswered = questionManager.isQuestionAnswered(
                      index,
                    );
                    final isCurrent = index == currentIndex;

                    // Add margin only between circles, not on ends
                    final margin = index < totalQuestions - 1
                        ? EdgeInsets.only(right: minSpacing)
                        : EdgeInsets.zero;

                    return Container(
                      margin: margin,
                      child: _QuestionCircle(
                        number: index + 1,
                        isAnswered: isAnswered,
                        isCurrent: isCurrent,
                        size: finalCircleSize,
                        onTap: () => questionManager.navigateToQuestion(index),
                      ),
                    );
                  }),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _QuestionCircle extends StatelessWidget {
  final int number;
  final bool isAnswered;
  final bool isCurrent;
  final double size;
  final VoidCallback onTap;

  const _QuestionCircle({
    required this.number,
    required this.isAnswered,
    required this.isCurrent,
    required this.size,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isAnswered
              ? AppTheme.accentGreen
              : (isCurrent ? AppTheme.primaryGreen : Colors.grey[300]),
          border: Border.all(
            color: isCurrent ? AppTheme.primaryGreen : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            if (isCurrent)
              BoxShadow(
                color: AppTheme.primaryGreen.withOpacity(0.3),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
          ],
        ),
        child: Center(
          child: isAnswered
              ? Icon(Icons.check, color: Colors.white, size: size * 0.5)
              : Text(
                  '$number',
                  style: TextStyle(
                    color: isCurrent ? Colors.white : Colors.grey[700],
                    fontSize: size * 0.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
    );
  }
}

class _CompactProgressBar extends StatelessWidget {
  final EnglishQuestionManager questionManager;

  const _CompactProgressBar({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EnglishQuestion>(
      stream: questionManager.currentQuestionStream,
      // FIXED: Provide initial data to calculate progress immediately
      initialData: questionManager.currentQuestion,
      builder: (context, snapshot) {
        // FIXED: Simplified current index calculation
        final currentIndex = questionManager.currentQuestionNumber;
        final totalQuestions = questionManager.totalQuestions;
        final progress = totalQuestions > 0
            ? currentIndex / totalQuestions
            : 0.0;

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Text(
                'Q$currentIndex/$totalQuestions',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkGreen,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryGreen,
                  ),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: 12),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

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

class _QuestionDisplay extends StatelessWidget {
  final EnglishQuestionManager questionManager;

  const _QuestionDisplay({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<EnglishQuestion>(
      stream: questionManager.currentQuestionStream,
      // FIXED: Provide initial data - this is the CRITICAL fix for the main issue
      initialData: questionManager.currentQuestion,
      builder: (context, questionSnapshot) {
        // FIXED: No loading state needed since initialData guarantees data
        final question = questionSnapshot.data!;

        return StreamBuilder<List<UserAnswer>>(
          stream: questionManager.answersStream,
          // FIXED: Provide initial data from manager's current answers
          initialData: questionManager.userAnswers,
          builder: (context, answersSnapshot) {
            return Container(
              color: AppTheme.lightGreen,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  _buildRecordingStatus(questionManager),
                  SizedBox(height: 16),
                  _buildQuestionText(question.questionText),
                  SizedBox(height: 12),
                  _buildUserAnswer(questionManager),
                  SizedBox(height: 16),
                  // ENHANCED: Optimized options building
                  _buildOptions(question, answersSnapshot.data),
                  SizedBox(height: 80),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRecordingStatus(EnglishQuestionManager qm) {
    return StreamBuilder<bool>(
      stream: qm.isRecordingStream,
      // FIXED: Provide initial data (ASR starts as not recording)
      initialData: false,
      builder: (context, recordingSnapshot) {
        return StreamBuilder<bool>(
          stream: qm.asrLoadingStream,
          // FIXED: Provide initial data (ASR starts as not loading)
          initialData: false,
          builder: (context, loadingSnapshot) {
            final isRecording = recordingSnapshot.data!;
            final isLoading = loadingSnapshot.data!;

            if (isRecording) {
              return Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(Icons.mic, color: AppTheme.primaryGreen, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Listening...',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            } else if (isLoading) {
              return Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Processing...',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkGreen,
                      ),
                    ),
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
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.4,
          color: AppTheme.darkGreen,
        ),
        textAlign: TextAlign.left,
      ),
    );
  }

  Widget _buildUserAnswer(EnglishQuestionManager qm) {
    return StreamBuilder<String>(
      stream: qm.userAnswerStream,
      // FIXED: Provide initial empty string to avoid null state
      initialData: '',
      builder: (context, snapshot) {
        final answerText = snapshot.data ?? '';
        if (answerText.isEmpty) return SizedBox.shrink();

        return Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.mic, color: AppTheme.primaryGreen, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'You said: "$answerText"',
                  style: TextStyle(color: AppTheme.primaryGreen, fontSize: 14),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ENHANCED: Optimized options building - extracted from nested StreamBuilder
  Widget _buildOptions(EnglishQuestion question, List<UserAnswer>? answers) {
    // Find if this question has a stored answer
    String? selectedAnswer;
    if (answers != null) {
      for (var answer in answers) {
        if (answer.questionId == question.id) {
          selectedAnswer = answer.answerText;
          break;
        }
      }
    }

    return Column(
      children: question.options.map((option) {
        final isSelected = selectedAnswer == option;

        return Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () =>
                  questionManager.handleOptionSelectionWithConfirmation(option),
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 200),
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryGreen
                        : Colors.grey[300]!,
                    width: isSelected ? 2 : 1,
                  ),
                  color: isSelected
                      ? AppTheme.primaryGreen.withOpacity(0.1)
                      : Colors.white,
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppTheme.primaryGreen.withOpacity(0.2),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppTheme.darkGreen,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle,
                        color: AppTheme.primaryGreen,
                        size: 20,
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CircularRecordingButton extends StatelessWidget {
  final EnglishQuestionManager questionManager;

  const _CircularRecordingButton({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    // ENHANCED: Dynamic positioning based on screen height - from Yoruba screen
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomPosition = screenHeight * 0.22; // 22% from bottom

    return Positioned(
      right: 16,
      bottom: bottomPosition,
      child: StreamBuilder<bool>(
        stream: questionManager.isRecordingStream,
        // FIXED: Provide initial data (starts as not recording)
        initialData: false,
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

class _RecordButtonState extends State<_RecordButton>
    with SingleTickerProviderStateMixin {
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
    // ENHANCED: Added wave animation from Yoruba screen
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
            color: widget.isRecording
                ? AppTheme.primaryGreen
                : Colors.grey[400],
            boxShadow: [
              BoxShadow(
                color:
                    (widget.isRecording
                            ? AppTheme.primaryGreen
                            : Colors.grey[400]!)
                        .withOpacity(0.3),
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
              color: AppTheme.primaryGreen.withOpacity(0.5 * (1 - value)),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

class _BottomControls extends StatelessWidget {
  final EnglishQuestionManager questionManager;

  const _BottomControls({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: StreamBuilder<bool>(
        stream: questionManager.isPlayingStream,
        // FIXED: Provide initial data (TTS starts as not playing)
        initialData: false,
        builder: (context, playingSnapshot) {
          return StreamBuilder<bool>(
            stream: questionManager.isLoadingStream,
            // FIXED: Provide initial data (TTS starts as not loading)
            initialData: false,
            builder: (context, loadingSnapshot) {
              final isPlaying = playingSnapshot.data!;
              final isLoading = loadingSnapshot.data!;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ENHANCED: Progress info - from Yoruba screen
                  StreamBuilder<List<UserAnswer>>(
                    stream: questionManager.answersStream,
                    // FIXED: Provide initial data
                    initialData: questionManager.userAnswers,
                    builder: (context, answersSnapshot) {
                      final answeredCount = answersSnapshot.data?.length ?? 0;
                      final totalQuestions = questionManager.totalQuestions;

                      return Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Answered: $answeredCount/$totalQuestions',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                            if (answeredCount == totalQuestions)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 14,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'All answered',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),

                  // ENHANCED: Navigation buttons with proper spacing
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ControlButton(
                        icon: Icons.skip_previous,
                        onPressed: questionManager.previousQuestion,
                      ),
                      isLoading
                          ? SizedBox(
                              width: 48,
                              height: 48,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                            )
                          : _ControlButton(
                              icon: isPlaying ? Icons.stop : Icons.play_arrow,
                              onPressed: isPlaying
                                  ? questionManager.stop
                                  : questionManager.replayCurrentQuestion,
                              isPrimary: true,
                            ),
                      _ControlButton(
                        icon: Icons.skip_next,
                        onPressed: () =>
                            questionManager.navigateToNextUnanswered(),
                      ),
                    ],
                  ),

                  // ENHANCED: Review & Submit button - from Yoruba screen
                  SizedBox(height: 12),
                  StreamBuilder<List<UserAnswer>>(
                    stream: questionManager.answersStream,
                    // FIXED: Provide initial data
                    initialData: questionManager.userAnswers,
                    builder: (context, snapshot) {
                      final hasAnswers = (snapshot.data?.isNotEmpty ?? false);

                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: hasAnswers
                              ? () => _navigateToReviewScreen(context)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.accentGreen,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.grey[300],
                            padding: EdgeInsets.symmetric(vertical: 12),
                          ),
                          icon: Icon(Icons.assignment_turned_in),
                          label: Text('Review & Submit'),
                        ),
                      );
                    },
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // Helper method to navigate to review screen
  void _navigateToReviewScreen(BuildContext context) {
    if (questionManager.userAnswers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please answer at least one question before reviewing.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => SurveyReviewScreen(
          answers: questionManager.userAnswers,
          diseaseId: questionManager.currentDiseaseId,
          diseaseName: 'Survey', // This would be dynamic in real app
          questions: questionManager.questions,
          onSubmissionComplete: () {
            if (context.mounted) {
              Navigator.of(context).pop(true);
            }
          },
        ),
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
        color: isPrimary ? AppTheme.primaryGreen : Colors.grey[200],
      ),
      child: IconButton(
        icon: Icon(icon, color: isPrimary ? Colors.white : Colors.grey[700]),
        onPressed: onPressed,
      ),
    );
  }
}
