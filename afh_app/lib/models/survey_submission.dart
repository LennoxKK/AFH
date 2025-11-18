// lib/models/survey_submission.dart - UPDATE the UserAnswer class:

class LocationCoords {
  final double latitude;
  final double longitude;

  LocationCoords({
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toJson() {
    return {
      'lat': latitude,
      'long': longitude,
    };
  }
}

class Answer {
  final int questionId;
  final String answerText;

  Answer({
    required this.questionId,
    required this.answerText,
  });

  Map<String, dynamic> toJson() {
    return {
      'question_id': questionId,
      'answer_text': answerText,
    };
  }
}

class SurveySubmissionResponse {
  final bool success;
  final String? message;
  final dynamic data;

  SurveySubmissionResponse({
    required this.success,
    this.message,
    this.data,
  });

  factory SurveySubmissionResponse.fromJson(Map<String, dynamic> json) {
    return SurveySubmissionResponse(
      success: json['success'] ?? false,
      message: json['message'],
      data: json['data'],
    );
  }
}
class UserAnswer {
  final int questionId;
  final String questionText;
  final String answerText;
  final DateTime timestamp;
  final int diseaseId; // ADD this field

  UserAnswer({
    required this.questionId,
    required this.questionText,
    required this.answerText,
    required this.diseaseId, // ADD this parameter
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'question_id': questionId,
      'question_text': questionText,
      'answer_text': answerText,
      'disease_id': diseaseId, // ADD this to JSON
      'timestamp': timestamp.toIso8601String(),
    };
  }
}