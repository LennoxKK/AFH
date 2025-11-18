// lib/models/english_question.dart

class EnglishQuestion {
  final int id;
  final int diseaseId;
  final String questionText;
  final int order;
  final bool isActive;
  final List<QuestionChoice> choices;

  EnglishQuestion({
    required this.id,
    required this.diseaseId,
    required this.questionText,
    required this.order,
    required this.isActive,
    required this.choices,
  });

  // Get options as List<String> for compatibility with existing widgets
  List<String> get options => choices.map((choice) => choice.choiceText).toList();

  // For TTS - we'll use the question text
  String get ttsText => questionText;

  factory EnglishQuestion.fromJson(Map<String, dynamic> json) {
    return EnglishQuestion(
      id: json['id'],
      diseaseId: json['disease_id'],
      questionText: json['question_text'],
      order: json['order'],
      isActive: json['is_active'],
      choices: (json['choices'] as List)
          .map((choice) => QuestionChoice.fromJson(choice))
          .toList(),
    );
  }
}

class QuestionChoice {
  final int id;
  final int questionId;
  final String choiceText;
  final int choiceOrder;

  QuestionChoice({
    required this.id,
    required this.questionId,
    required this.choiceText,
    required this.choiceOrder,
  });

  factory QuestionChoice.fromJson(Map<String, dynamic> json) {
    return QuestionChoice(
      id: json['id'],
      questionId: json['question_id'],
      choiceText: json['choice_text'],
      choiceOrder: json['choice_order'],
    );
  }
}

class DiseaseQuestionsResponse {
  final bool success;
  final DiseaseQuestionsData data;

  DiseaseQuestionsResponse({
    required this.success,
    required this.data,
  });

  factory DiseaseQuestionsResponse.fromJson(Map<String, dynamic> json) {
    return DiseaseQuestionsResponse(
      success: json['success'],
      data: DiseaseQuestionsData.fromJson(json['data']),
    );
  }
}

class DiseaseQuestionsData {
  final int diseaseId;
  final String diseaseName;
  final String description;
  final String imagePath;
  final bool isActive;
  final List<EnglishQuestion> questions;

  DiseaseQuestionsData({
    required this.diseaseId,
    required this.diseaseName,
    required this.description,
    required this.imagePath,
    required this.isActive,
    required this.questions,
  });

  factory DiseaseQuestionsData.fromJson(Map<String, dynamic> json) {
    return DiseaseQuestionsData(
      diseaseId: json['disease_id'],
      diseaseName: json['disease_name'],
      description: json['description'],
      imagePath: json['image_path'],
      isActive: json['is_active'],
      questions: (json['questions'] as List)
          .map((question) => EnglishQuestion.fromJson(question))
          .toList(),
    );
  }
}