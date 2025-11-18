// lib/screens/survey_review_screen.dart

import 'package:flutter/material.dart';
import '../managers/english_question_manager.dart';
import '../models/english_question.dart';
import '../models/survey_submission.dart';
import '../services/english_question_service.dart';
import '../theme/app_theme.dart';

class SurveyReviewScreen extends StatefulWidget {
  final List<UserAnswer> answers;
  final int diseaseId;
  final String diseaseName;
  final VoidCallback onSubmissionComplete; // Callback to navigate to next disease
  final List<EnglishQuestion> questions;

  const SurveyReviewScreen({
    Key? key,
    required this.answers,
    required this.diseaseId,
    required this.diseaseName,
    required this.onSubmissionComplete,
    required this.questions,
  }) : super(key: key);

  @override
  State<SurveyReviewScreen> createState() => _SurveyReviewScreenState();
}

class _SurveyReviewScreenState extends State<SurveyReviewScreen> {
  late EnglishQuestionService _questionService;
  bool _isSubmitting = false;
  bool _showLocationStatus = false;
  String _locationStatus = 'Getting location...';
  
  // EDITED: Track edited answers in a map
  late Map<int, String> _editedAnswers;

  @override
  void initState() {
    super.initState();
    _questionService = EnglishQuestionService();
    
    // Initialize edited answers from current answers
    _editedAnswers = {};
    for (var answer in widget.answers) {
      _editedAnswers[answer.questionId] = answer.answerText;
    }
  }

  // Helper: Get answer for a specific question
  String? _getAnswerForQuestion(int questionId) {
    return _editedAnswers[questionId];
  }

  // NEW: Handle answer editing
  void _editAnswer(int questionId, String newAnswer) {
    setState(() {
      _editedAnswers[questionId] = newAnswer;
    });
  }

  // NEW: Handle submission
  Future<void> _handleSubmit() async {
    if (_editedAnswers.isEmpty) {
      _showError('Please answer at least one question before submitting.');
      return;
    }

    setState(() => _isSubmitting = true);
    setState(() => _showLocationStatus = true);

    try {
      // Get current location (optional - doesn't block submission if fails)
      LocationCoords? location = await _questionService.getCurrentLocation();
      
      if (mounted) {
        setState(() {
          _locationStatus = location != null 
              ? '📍 Location: ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}'
              : '📍 Location: Not available';
        });
      }

      // Wait a moment to show location status
      await Future.delayed(Duration(milliseconds: 500));

      if (!mounted) return;

      // Build answers array from edited answers
      final answersToSubmit = _editedAnswers.entries.map((entry) {
        return Answer(
          questionId: entry.key,
          answerText: entry.value,
        );
      }).toList();

      // Submit survey
      final response = await _questionService.submitSurveyAnswers(
        diseaseId: widget.diseaseId,
        answers: answersToSubmit,
        location: location,
      );

      if (!mounted) return;

      if (response != null && response.success) {
        // Show success dialog
        _showSuccessDialog();
      } else {
        _showError(
          response?.message ?? 'Failed to submit survey. Please try again.'
        );
      }
    } catch (e) {
      if (mounted) {
        _showError('Error submitting survey: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _showSuccessDialog() {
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
        content: Text(
          'Your ${widget.diseaseName} survey has been submitted successfully.',
          style: TextStyle(color: Colors.grey[700], fontSize: 15),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              widget.onSubmissionComplete(); // Navigate to next disease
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // Prevent going back during submission
        return !_isSubmitting;
      },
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
        '${widget.diseaseName} - Review Answers',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 18,
          color: AppTheme.darkGreen,
        ),
      ),
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.darkGreen,
      elevation: 0,
      leading: _isSubmitting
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
        // Progress indicator
        if (_isSubmitting) ...[
          Container(
            padding: EdgeInsets.symmetric(vertical: 12),
            color: Colors.white,
            child: LinearProgressIndicator(
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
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
                if (_isSubmitting)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
                    ),
                  )
                else
                  Icon(Icons.location_on, color: AppTheme.primaryGreen, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _locationStatus,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.primaryGreen,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],

        // Answers list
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
                onEdit: _isSubmitting ? null : (newAnswer) => _editAnswer(question.id, newAnswer),
              );
            },
          ),
        ),

        // Bottom buttons
        _buildBottomBar(),
      ],
    );
  }

  Widget _buildBottomBar() {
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
      child: Row(
        children: [
          // Back button
          Expanded(
            child: OutlinedButton(
              onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.darkGreen,
                side: BorderSide(color: AppTheme.darkGreen),
                padding: EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text('Back'),
            ),
          ),
          SizedBox(width: 12),
          // Submit button
          Expanded(
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _handleSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
                disabledBackgroundColor: Colors.grey[300],
              ),
              child: _isSubmitting
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text('Submit Survey'),
            ),
          ),
        ],
      ),
    );
  }
}

// Widget for each answer review card
class _AnswerReviewCard extends StatelessWidget {
  final EnglishQuestion question;
  final String? currentAnswer;
  final Function(String)? onEdit;

  const _AnswerReviewCard({
    required this.question,
    required this.currentAnswer,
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
          color: currentAnswer != null ? AppTheme.primaryGreen : Colors.grey[300]!,
          width: currentAnswer != null ? 2 : 1,
        ),
        boxShadow: currentAnswer != null
            ? [
                BoxShadow(
                  color: AppTheme.primaryGreen.withOpacity(0.1),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                )
              ]
            : [],
      ),
      child: ExpansionTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Q: ${question.questionText}',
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
                    Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 16),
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
                                color: isSelected ? AppTheme.primaryGreen : Colors.grey[300]!,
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
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(Icons.check_circle, color: AppTheme.primaryGreen, size: 20),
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