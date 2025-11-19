// lib/screens/yoruba_review_screen.dart - COMPLETE SUBMISSION WITH TIMING

import 'dart:io';
import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';
import '../models/yoruba_questions.dart';
import '../services/yoruba_question_service.dart';
import '../theme/app_theme.dart';

class YorubaReviewScreen extends StatefulWidget {
  final List<YorubaAnswer> answers;
  final int diseaseId;
  final String diseaseName;
  final VoidCallback onSubmissionComplete;
  final List<YorubaQuestion> questions;
  final Duration? totalSurveyDuration; // NEW: Survey timing data

  const YorubaReviewScreen({
    Key? key,
    required this.answers,
    required this.diseaseId,
    required this.diseaseName,
    required this.onSubmissionComplete,
    required this.questions,
    this.totalSurveyDuration, // NEW
  }) : super(key: key);

  @override
  State<YorubaReviewScreen> createState() => _YorubaReviewScreenState();
}

class _YorubaReviewScreenState extends State<YorubaReviewScreen> {
  late YorubaQuestionService _questionService;
  bool _isExporting = false;
  String _locationStatus = 'Getting location...';
  bool _showLocationStatus = false;

  late Map<int, String> _editedAnswers;

  @override
  void initState() {
    super.initState();
    _questionService = YorubaQuestionService();

    _editedAnswers = {};
    for (var answer in widget.answers) {
      _editedAnswers[answer.questionId] = answer.answerText;
    }
  }

  String? _getAnswerForQuestion(int questionId) {
    return _editedAnswers[questionId];
  }

  void _editAnswer(int questionId, String newAnswer) {
    setState(() {
      _editedAnswers[questionId] = newAnswer;
    });
  }

  // NEW: Format duration for display
  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  Future<void> _handleExport() async {
    if (_editedAnswers.isEmpty) {
      _showError('Please answer at least one question before exporting.');
      return;
    }

    setState(() {
      _isExporting = true;
      _showLocationStatus = true;
    });

    try {
      // Get location
      Map<String, double>? location = await _questionService
          .getCurrentLocation();

      if (mounted) {
        setState(() {
          _locationStatus = location != null
              ? '📍 Location: ${location['latitude']?.toStringAsFixed(4)}, ${location['longitude']?.toStringAsFixed(4)}'
              : '📍 Location: Not available';
        });
      }

      await Future.delayed(Duration(milliseconds: 500));

      if (!mounted) return;

      // Build answers from edited data
      final answersToExport = _editedAnswers.entries.map((entry) {
        return YorubaAnswer(
          questionId: entry.key,
          questionText: widget.questions
              .firstWhere((q) => q.id == entry.key)
              .questionText,
          answerText: entry.value,
          diseaseId: widget.diseaseId,
        );
      }).toList();

      // Export to CSV
      final file = await _questionService.exportSurveyToCSV(
        diseaseId: widget.diseaseId,
        diseaseName: widget.diseaseName,
        answers: answersToExport,
      );

      if (!mounted) return;

      if (file != null) {
        _showSuccessDialog(file);
      } else {
        _showError('Failed to export survey to CSV. Please try again.');
      }
    } catch (e) {
      if (mounted) {
        _showError('Error exporting survey: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  void _showSuccessDialog(File csvFile) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            SizedBox(width: 12),
            Text(
              'Success!',
              style: TextStyle(
                color: AppTheme.darkGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your ${widget.diseaseName} survey has been exported successfully.',
              style: TextStyle(color: Colors.grey[700], fontSize: 15),
            ),
            SizedBox(height: 16),

            // NEW: Display timing information
            if (widget.totalSurveyDuration != null) ...[
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.accentGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.accentGreen.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.timer, color: AppTheme.accentGreen, size: 20),
                    SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Survey Duration',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          _formatDuration(widget.totalSurveyDuration),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.accentGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12),
            ],

            // File info
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '📄 File: ${csvFile.path.split('/').last}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontFamily: 'monospace',
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '📊 Size: ${_questionService.getFileSizeString(csvFile.lengthSync())}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  SizedBox(height: 4),
                  Text(
                    '✅ ${_editedAnswers.length} questions answered',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              widget.onSubmissionComplete(); // Trigger callback
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: Text('Continue'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 4),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => !_isExporting,
      child: Scaffold(
        backgroundColor: AppTheme.lightGreen,
        appBar: _buildAppBar(),
        body: _buildBody(),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        '${widget.diseaseName} - Dúkúdu Ìdáhun',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 18,
          color: AppTheme.darkGreen,
        ),
      ),
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.darkGreen,
      elevation: 0,
      leading: _isExporting
          ? null
          : IconButton(
              icon: Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
    );
  }

  Widget _buildBody() {
    return Column(
      children: [
        // Progress indicator when exporting
        if (_isExporting) ...[
          Container(
            padding: EdgeInsets.symmetric(vertical: 12),
            color: Colors.white,
            child: Column(
              children: [
                LinearProgressIndicator(
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryGreen,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Exporting survey data...',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.darkGreen,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],

        // Location status
        if (_showLocationStatus) ...[
          Container(
            padding: EdgeInsets.all(12),
            margin: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Row(
              children: [
                if (_isExporting)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryGreen,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.location_on,
                    color: AppTheme.primaryGreen,
                    size: 16,
                  ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _locationStatus,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.darkGreen,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // NEW: Survey summary card
        _SurveySummaryCard(
          totalQuestions: widget.questions.length,
          answeredQuestions: _editedAnswers.length,
          surveyDuration: widget.totalSurveyDuration,
        ),

        // Questions list
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.all(12),
            itemCount: widget.questions.length,
            itemBuilder: (context, index) {
              final question = widget.questions[index];
              final currentAnswer = _getAnswerForQuestion(question.id);

              return _AnswerReviewCard(
                question: question,
                currentAnswer: currentAnswer,
                questionNumber: index + 1,
                onEdit: _isExporting
                    ? null
                    : (newAnswer) => _editAnswer(question.id, newAnswer),
              );
            },
          ),
        ),

        _buildBottomBar(),
      ],
    );
  }

  Widget _buildBottomBar() {
    final completionRate =
        (_editedAnswers.length / widget.questions.length * 100).round();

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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Completion indicator
          Row(
            children: [
              Icon(
                completionRate == 100 ? Icons.check_circle : Icons.info_outline,
                color: completionRate == 100
                    ? AppTheme.accentGreen
                    : Colors.orange,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                '$completionRate% Complete (${_editedAnswers.length}/${widget.questions.length})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: completionRate == 100
                      ? AppTheme.accentGreen
                      : Colors.orange,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),

          // Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isExporting
                      ? null
                      : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.darkGreen,
                    side: BorderSide(color: AppTheme.darkGreen),
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text('Back'),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isExporting ? null : _handleExport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12),
                    disabledBackgroundColor: Colors.grey[300],
                  ),
                  child: _isExporting
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white,
                                ),
                              ),
                            ),
                            SizedBox(width: 12),
                            Text('Exporting...'),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.file_download, size: 20),
                            SizedBox(width: 8),
                            Text('Export CSV'),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// NEW: SURVEY SUMMARY CARD
// ============================================================================

class _SurveySummaryCard extends StatelessWidget {
  final int totalQuestions;
  final int answeredQuestions;
  final Duration? surveyDuration;

  const _SurveySummaryCard({
    required this.totalQuestions,
    required this.answeredQuestions,
    this.surveyDuration,
  });

  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  @override
  Widget build(BuildContext context) {
    final completionRate = (answeredQuestions / totalQuestions * 100).round();

    return Container(
      margin: EdgeInsets.all(12),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Survey Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.darkGreen,
            ),
          ),
          SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _SummaryItem(
                  icon: Icons.quiz,
                  label: 'Questions',
                  value: '$answeredQuestions/$totalQuestions',
                  color: AppTheme.primaryGreen,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: _SummaryItem(
                  icon: Icons.percent,
                  label: 'Complete',
                  value: '$completionRate%',
                  color: AppTheme.accentGreen,
                ),
              ),
              if (surveyDuration != null) ...[
                SizedBox(width: 12),
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.timer,
                    label: 'Duration',
                    value: _formatDuration(surveyDuration),
                    color: Colors.blue[700]!,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
        ],
      ),
    );
  }
}

// ============================================================================
// ANSWER REVIEW CARD (Enhanced with question number)
// ============================================================================

class _AnswerReviewCard extends StatelessWidget {
  final YorubaQuestion question;
  final String? currentAnswer;
  final int questionNumber;
  final Function(String)? onEdit;

  const _AnswerReviewCard({
    required this.question,
    required this.currentAnswer,
    required this.questionNumber,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: currentAnswer != null
              ? AppTheme.primaryGreen
              : Colors.grey[300]!,
          width: currentAnswer != null ? 2 : 1,
        ),
        boxShadow: currentAnswer != null
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withOpacity(0.1),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: ExpansionTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Question number badge
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: currentAnswer != null
                    ? AppTheme.accentGreen.withOpacity(0.2)
                    : Colors.grey[200],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Question $questionNumber',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: currentAnswer != null
                      ? AppTheme.accentGreen
                      : Colors.grey[600],
                ),
              ),
            ),
            SizedBox(height: 8),

            Text(
              question.questionText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkGreen,
              ),
            ),
            SizedBox(height: 8),

            if (currentAnswer != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppTheme.primaryGreen,
                      size: 16,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'A: $currentAnswer',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'Not answered',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.red,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Change Answer:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 12),
                Column(
                  children: question.options.map((option) {
                    final isSelected = currentAnswer == option;
                    return Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: onEdit != null ? () => onEdit!(option) : null,
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: EdgeInsets.all(12),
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
                                  : Colors.grey[50],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    option,
                                    style: TextStyle(
                                      fontSize: 14,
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
