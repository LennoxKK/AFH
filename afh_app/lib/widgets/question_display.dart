// lib/widgets/question_display.dart

import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';
import '../models/yoruba_questions.dart';
class QuestionDisplay extends StatelessWidget {
  final QuestionManager questionManager;

  const QuestionDisplay({Key? key, required this.questionManager}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<YorubaQuestion>(
      stream: questionManager.currentQuestionStream,
      initialData: questionManager.currentQuestion,
      builder: (context, snapshot) {
        final question = snapshot.data;
        if (question == null) {
          return Center(child: CircularProgressIndicator());
        }
        
        return Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildQuestionText(question),
              SizedBox(height: 20),
              _buildUserAnswerFeedback(),
              _buildAnswerOptions(question),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuestionText(YorubaQuestion question) {
    return Text(
      question.questionText,
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      textAlign: TextAlign.center,
    );
  }

  Widget _buildUserAnswerFeedback() {
    return StreamBuilder<String>(
      stream: questionManager.userAnswerStream,
      builder: (context, answerSnapshot) {
        if (answerSnapshot.hasData && answerSnapshot.data!.isNotEmpty) {
          return Container(
            margin: EdgeInsets.only(bottom: 20),
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.mic, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'You said: "${answerSnapshot.data}"',
                  style: TextStyle(color: Colors.blue[800]),
                ),
              ],
            ),
          );
        }
        return SizedBox.shrink();
      },
    );
  }

  Widget _buildAnswerOptions(YorubaQuestion question) {
    return Expanded(
      child: ListView(
        children: question.options.map((option) => 
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: ElevatedButton(
              onPressed: () => questionManager.handleButtonAnswer(option),
              style: ElevatedButton.styleFrom(
                minimumSize: Size(double.infinity, 50),
              ),
              child: Text(
                option,
                style: TextStyle(fontSize: 16),
              ),
            ),
          ),
        ).toList(),
      ),
    );
  }
}