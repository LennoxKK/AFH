// lib/screens/yoruba_review_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';
import '../models/yoruba_questions.dart';
import '../services/yoruba_question_service.dart';

class YorubaReviewScreen extends StatefulWidget {
  final List<YorubaAnswer> answers;
  final int diseaseId;
  final String diseaseName;
  final VoidCallback onSubmissionComplete;
  final List<YorubaQuestion> questions;

  const YorubaReviewScreen({
    Key? key,
    required this.answers,
    required this.diseaseId,
    required this.diseaseName,
    required this.onSubmissionComplete,
    required this.questions,
  }) : super(key: key);

  @override
  State<YorubaReviewScreen> createState() => _YorubaReviewScreenState();
}

class _YorubaReviewScreenState extends State<YorubaReviewScreen> {
  late YorubaQuestionService _questionService;
  bool _isExporting = false;
  String _locationStatus = 'Getting location...';
  bool _showLocationStatus = false;
  
  // Track edited answers
  late Map<int, String> _editedAnswers;

  @override
  void initState() {
    super.initState();
    _questionService = YorubaQuestionService();
    
    // Initialize edited answers from current answers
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

  Future<void> _handleExport() async {
    if (_editedAnswers.isEmpty) {
      _showError('Please answer at least one question before exporting.');
      return;
    }

    setState(() => _isExporting = true);
    setState(() => _showLocationStatus = true);

    try {
      // Get current location (optional)
      Map<String, double>? location = await _questionService.getCurrentLocation();
      
      if (mounted) {
        setState(() {
          _locationStatus = location != null 
              ? '📍 Location: ${location['latitude']?.toStringAsFixed(4)}, ${location['longitude']?.toStringAsFixed(4)}'
              : '📍 Location: Not available';
        });
      }

      await Future.delayed(Duration(milliseconds: 500));

      if (!mounted) return;

      // Build answers array from edited answers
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
                color: Colors.grey[800],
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
              'Your ${widget.diseaseName} survey has been exported to CSV.',
              style: TextStyle(color: Colors.grey[700], fontSize: 15),
            ),
            SizedBox(height: 12),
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
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onSubmissionComplete();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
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
      onWillPop: () async => !_isExporting,
      child: Scaffold(
        backgroundColor: Color(0xFFF8F9FA),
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
          color: Colors.grey[800],
        ),
      ),
      backgroundColor: Colors.white,
      foregroundColor: Colors.grey[800],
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
        if (_isExporting) ...[
          Container(
            padding: EdgeInsets.symmetric(vertical: 12),
            color: Colors.white,
            child: LinearProgressIndicator(
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A73E8)),
            ),
          ),
        ],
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
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A73E8)),
                    ),
                  )
                else
                  Icon(Icons.location_on, color: Color(0xFF1A73E8), size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _locationStatus,
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF1A73E8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
                onEdit: _isExporting ? null : (newAnswer) => _editAnswer(question.id, newAnswer),
              );
            },
          ),
        ),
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
          Expanded(
            child: OutlinedButton(
              onPressed: _isExporting ? null : () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.grey[700],
                side: BorderSide(color: Colors.grey[400]!),
                padding: EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text('Back'),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: _isExporting ? null : _handleExport,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1A73E8),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12),
                disabledBackgroundColor: Colors.grey[300],
              ),
              child: _isExporting
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Text('Export CSV'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AnswerReviewCard extends StatelessWidget {
  final YorubaQuestion question;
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
          color: currentAnswer != null ? Color(0xFF1A73E8) : Colors.grey[300]!,
          width: currentAnswer != null ? 2 : 1,
        ),
        boxShadow: currentAnswer != null
            ? [
                BoxShadow(
                  color: Color(0xFF1A73E8).withOpacity(0.1),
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
                color: Colors.grey[800],
              ),
            ),
            SizedBox(height: 8),
            if (currentAnswer != null)
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Color(0xFF1A73E8).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: Color(0xFF1A73E8), size: 16),
                    SizedBox(width: 6),
                    Text(
                      'A: $currentAnswer',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF1A73E8),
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
                                color: isSelected ? Color(0xFF1A73E8) : Colors.grey[300]!,
                                width: isSelected ? 2 : 1,
                              ),
                              color: isSelected
                                  ? Color(0xFF1A73E8).withOpacity(0.1)
                                  : Colors.grey[50],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    option,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey[800],
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  Icon(Icons.check_circle, color: Color(0xFF1A73E8), size: 20),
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