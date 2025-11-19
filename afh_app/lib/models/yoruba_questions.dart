// lib/models/yoruba_questions.dart - UPDATED with all 3 diseases

class YorubaQuestion {
  final int id;
  final int diseaseId;
  final String questionText;
  final List<String> options;
  final String ttsText;

  YorubaQuestion({
    required this.id,
    required this.diseaseId,
    required this.questionText,
    required this.options,
    required this.ttsText,
  });
}
// NEW: Answer tracking class
class YorubaAnswer {
  final int questionId;
  final String questionText;
  final String answerText;
  final DateTime timestamp;
  final int diseaseId;

  YorubaAnswer({
    required this.questionId,
    required this.questionText,
    required this.answerText,
    required this.diseaseId,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'question_id': questionId,
      'question_text': questionText,
      'answer_text': answerText,
      'disease_id': diseaseId,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

// MALARIA QUESTIONS - diseaseId: 1
List<YorubaQuestion> malariaYorubaQuestions = [
  YorubaQuestion(
    id: 1,
    diseaseId: 1,
    questionText: 'Ṣe o ni ibadandun (fever) ni ọdún méjì sẹyìn?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ni ibadandun ni ọdún méjì sẹyìn?',
  ),
  YorubaQuestion(
    id: 2,
    diseaseId: 1,
    questionText: 'Ṣe o ni ẹtí rẹ ń pa tàbí ara rẹ ń ṣubù?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ni ẹtí rẹ ń pa tàbí ara rẹ ń ṣubù?',
  ),
  YorubaQuestion(
    id: 3,
    diseaseId: 1,
    questionText: 'Ṣe o ni ikunra (chills) tàbí ẹkún rẹ ń rìn?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ni ikunra tàbí ẹkún rẹ ń rìn?',
  ),
  YorubaQuestion(
    id: 4,
    diseaseId: 1,
    questionText: 'Ṣe o fẹ́ ka iyalẹnu tàbí dà ara rẹ lẹ́kọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o fẹ́ ka iyalẹnu tàbí dà ara rẹ lẹ́kọ?',
  ),
  YorubaQuestion(
    id: 5,
    diseaseId: 1,
    questionText: 'Ṣe o jẹ ọkùnrin tàbí obinrin?',
    options: ['Ọkùnrin', 'Obinrin'],
    ttsText: 'Ṣe o jẹ ọkùnrin tàbí obinrin?',
  ),
  YorubaQuestion(
    id: 6,
    diseaseId: 1,
    questionText: 'Ṣe o ju ẹdún 35 lọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ju ẹdún 35 lọ?',
  ),
  YorubaQuestion(
    id: 7,
    diseaseId: 1,
    questionText: 'Ṣe ẹni mẹrin pọ̀ ju ni ẹbí rẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe ẹni mẹrin pọ̀ ju ni ẹbí rẹ?',
  ),
  YorubaQuestion(
    id: 8,
    diseaseId: 1,
    questionText: 'Ṣe o ti gba tọ́jú fún iba ni ọdún tó koja?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ti gba tọ́jú fún iba ni ọdún tó koja?',
  ),
  YorubaQuestion(
    id: 9,
    diseaseId: 1,
    questionText: 'Ṣe o gbàgbọ́ pé àwọn ayipada ojú ọjọ́ ń fà ìṣẹ̀lẹ̀ iba ni àgbègbè rẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o gbàgbọ́ pé àwọn ayipada ojú ọjọ́ ń fà ìṣẹ̀lẹ̀ iba ni àgbègbè rẹ?',
  ),
  YorubaQuestion(
    id: 10,
    diseaseId: 1,
    questionText: 'Ṣe o fẹ́ gba ìmọ̀ràn ìdẹ́kùn iba nípàṣẹ ìkànnì yìí?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o fẹ́ gba ìmọ̀ràn ìdẹ́kùn iba nípàṣẹ ìkànnì yìí?',
  ),
];

// CHOLERA QUESTIONS - diseaseId: 2
List<YorubaQuestion> choleraYorubaQuestions = [
  YorubaQuestion(
    id: 11,
    diseaseId: 2,
    questionText: 'Ṣe o ni ìrọ̀jà (diarrhea) tí ó dára funfun?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ni ìrọ̀jà tí ó dára funfun?',
  ),
  YorubaQuestion(
    id: 12,
    diseaseId: 2,
    questionText: 'Ṣe ara rẹ ń ṣubù nítorí òmì?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe ara rẹ ń ṣubù nítorí òmì?',
  ),
  YorubaQuestion(
    id: 13,
    diseaseId: 2,
    questionText: 'Ṣe o ni iwọ̀n-iwọ̀n sì o ń kù oníru?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ni iwọ̀n-iwọ̀n sì o ń kù oníru?',
  ),
  YorubaQuestion(
    id: 14,
    diseaseId: 2,
    questionText: 'Ṣe o ti rí ẹnìkan pẹ̀lú àwọn ìṣẹ̀ẹ̀ yìi ni àgbègbè rẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ti rí ẹnìkan pẹ̀lú àwọn ìṣẹ̀ẹ̀ yìi ni àgbègbè rẹ?',
  ),
  YorubaQuestion(
    id: 15,
    diseaseId: 2,
    questionText: 'Ṣe o jẹ ọkùnrin tàbí obinrin?',
    options: ['Ọkùnrin', 'Obinrin'],
    ttsText: 'Ṣe o jẹ ọkùnrin tàbí obinrin?',
  ),
  YorubaQuestion(
    id: 16,
    diseaseId: 2,
    questionText: 'Ṣe o ju ẹdún 35 lọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ju ẹdún 35 lọ?',
  ),
  YorubaQuestion(
    id: 17,
    diseaseId: 2,
    questionText: 'Ṣe o ti gba tọ́jú fún kọlera ni ọdún tó koja?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ti gba tọ́jú fún kọlera ni ọdún tó koja?',
  ),
  YorubaQuestion(
    id: 18,
    diseaseId: 2,
    questionText: 'Ṣe o gba tọ́jú fún kọlera púpọ̀ ju ni ìgbà òjò (April - October) ju ìgbà ẹ̀rùn (November - March) lọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o gba tọ́jú fún kọlera púpọ̀ ju ni ìgbà òjò ju ìgbà ẹ̀rùn lọ?',
  ),
  YorubaQuestion(
    id: 19,
    diseaseId: 2,
    questionText: 'Ṣe o gbàgbọ́ pé àwọn ayipada ojú ọjọ́ ń fà ìṣẹ̀lẹ̀ kọlera ni àgbègbè rẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o gbàgbọ́ pé àwọn ayipada ojú ọjọ́ ń fà ìṣẹ̀lẹ̀ kọlera ni àgbègbè rẹ?',
  ),
  YorubaQuestion(
    id: 20,
    diseaseId: 2,
    questionText: 'Ṣe o fẹ́ gba ìmọ̀ràn ìdẹ́kùn kọlera nípàṣẹ ìkànnì yìí?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o fẹ́ gba ìmọ̀ràn ìdẹ́kùn kọlera nípàṣẹ ìkànnì yìí?',
  ),
];

// HEAT STRESS QUESTIONS - diseaseId: 3
List<YorubaQuestion> heatStressYorubaQuestions = [
  YorubaQuestion(
    id: 21,
    diseaseId: 3,
    questionText: 'Ṣe o ti fẹ́ ràn ni ìtẹ̀jádé (direct sunlight)?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ti fẹ́ ràn ni ìtẹ̀jádé?',
  ),
  YorubaQuestion(
    id: 22,
    diseaseId: 3,
    questionText: 'Ṣe o ni ìgbìjàde (dizziness) tàbí ìkòkò (nausea)?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ni ìgbìjàde tàbí ìkòkò?',
  ),
  YorubaQuestion(
    id: 23,
    diseaseId: 3,
    questionText: 'Ṣe ara rẹ ń wà ní oòrùn (hot) púpọ̀?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe ara rẹ ń wà ní oòrùn púpọ̀?',
  ),
  YorubaQuestion(
    id: 24,
    diseaseId: 3,
    questionText: 'Ṣe o ń ṣìṣẹ̀ ní ìmọ̀tì tàbí ní ìgbíìmọ (sweat) púpọ̀?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ń ṣìṣẹ̀ ní ìmọ̀tì tàbí ní ìgbíìmọ púpọ̀?',
  ),
  YorubaQuestion(
    id: 25,
    diseaseId: 3,
    questionText: 'Ṣe o jẹ ọkùnrin tàbí obinrin?',
    options: ['Ọkùnrin', 'Obinrin'],
    ttsText: 'Ṣe o jẹ ọkùnrin tàbí obinrin?',
  ),
  YorubaQuestion(
    id: 26,
    diseaseId: 3,
    questionText: 'Ṣe o ju ẹdún 35 lọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ju ẹdún 35 lọ?',
  ),
  YorubaQuestion(
    id: 27,
    diseaseId: 3,
    questionText: 'Ṣe o ti gba tọ́jú fún ìyọnu oòrùn (heat stress) ni ọdún tó koja?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ti gba tọ́jú fún ìyọnu oòrùn ni ọdún tó koja?',
  ),
  YorubaQuestion(
    id: 28,
    diseaseId: 3,
    questionText: 'Ṣe o gba tọ́jú fún ìyọnu oòrùn púpọ̀ ju ni ìgbà ẹ̀rùn (November - March) ju ìgbà òjò (April - October) lọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o gba tọ́jú fún ìyọnu oòrùn púpọ̀ ju ni ìgbà ẹ̀rùn ju ìgbà òjò lọ?',
  ),
  YorubaQuestion(
    id: 29,
    diseaseId: 3,
    questionText: 'Ṣe o gbàgbọ́ pé àwọn ayipada ojú ọjọ́ ń fà ìṣẹ̀lẹ̀ ìyọnu oòrùn ni àgbègbè rẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o gbàgbọ́ pé àwọn ayipada ojú ọjọ́ ń fà ìṣẹ̀lẹ̀ ìyọnu oòrùn ni àgbègbè rẹ?',
  ),
  YorubaQuestion(
    id: 30,
    diseaseId: 3,
    questionText: 'Ṣe o fẹ́ gba ìmọ̀ràn ìdẹ́kùn ìyọnu oòrùn nípàṣẹ ìkànnì yìí?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o fẹ́ gba ìmọ̀ràn ìdẹ́kùn ìyọnu oòrùn nípàṣẹ ìkànnì yìí?',
  ),
];
// COMBINED LIST - Helper function to get questions by disease
List<YorubaQuestion> getYorubaQuestionsByDisease(int diseaseId) {
  switch (diseaseId) {
    case 1:
      return malariaYorubaQuestions;
    case 2:
      return choleraYorubaQuestions;
    case 3:
      return heatStressYorubaQuestions;
    default:
      return [];
  }
}

// All questions combined
List<YorubaQuestion> allYorubaQuestions = [
  ...malariaYorubaQuestions,
  ...choleraYorubaQuestions,
  ...heatStressYorubaQuestions,
];

// OLD - Keep for backward compatibility if needed
List<YorubaQuestion> yorubaQuestionsList = allYorubaQuestions;