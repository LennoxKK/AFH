class YorubaQuestion {
  final int id;
  final String questionText;
  final List<String> options;
  final String ttsText;

  YorubaQuestion({
    required this.id,
    required this.questionText,
    required this.options,
    required this.ttsText,
  });
}

List<YorubaQuestion> yorubaQuestionsList = [
  YorubaQuestion(
    id: 97,
    questionText: 'Ṣe o jọkunrin tàbí obinrin?',
    options: ['Obinrin', 'Ọkunrin'],
    ttsText: 'Ṣe o jọkunrin tàbí obinrin?',
  ),
  YorubaQuestion(
    id: 98,
    questionText: 'Ṣe o ju ọdún 35 lọ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ju ọdún mẹ́tàdínlógún lọ?',
  ),
  YorubaQuestion(
    id: 99,
    questionText: 'Ṣe a ju ẹnìyan mẹrin ni nínú ẹbí wa?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe a ju ẹnìyan mẹrin ni nínú ẹbí wa?',
  ),
  YorubaQuestion(
    id: 100,
    questionText: 'Ile-iṣọ iwosan rẹ wa ni Bariga, Lagos, Nigeria.',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ile-iṣọ iwosan rẹ wa ni Bariga, Lagos, Nigeria.',
  ),
  YorubaQuestion(
    id: 101,
    questionText: 'Ṣe o ti gbọ́ nipa ayipada ọjọ́-ọjọ́ tẹlẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ti gbọ́ nipa ayipada ọjọ́-ọjọ́ tẹlẹ?',
  ),
  YorubaQuestion(
    id: 102,
    questionText: 'A ti tọjú mi fún iba ọdun to koja?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'A ti tọjú mi fún iba ọdun to koja?',
  ),
  YorubaQuestion(
    id: 103,
    questionText: 'A ti tọjú mi fún iba pupọ ni akoko ọjọ́-ọjọ́ (Oṣù kẹrin sí ọwà) ju akoko ẹ̀rùn (Oṣù kọkànlá sí oṣù kẹta)?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'A ti tọjú mi fún iba pupọ ni akoko ọjọ́-ọjọ́ ju akoko ẹ̀rùn?',
  ),
  YorubaQuestion(
    id: 104,
    questionText: 'A ti tọjú mi fún iba pupọ ni ọdun to koja ju ọdun tẹlẹ lọ.',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'A ti tọjú mi fún iba pupọ ni ọdun to koja ju ọdun tẹlẹ lọ.',
  ),
  YorubaQuestion(
    id: 105,
    questionText: 'Ṣe o ro pe ayipada ninu ipo ọjọ-ọjọ nfa ipa lori awọn ẹ̀ṣẹ̀ iba ni ilu rẹ?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o ro pe ayipada ninu ipo ọjọ-ọjọ nfa ipa lori awọn ẹ̀ṣẹ̀ iba ni ilu rẹ?',
  ),
  YorubaQuestion(
    id: 106,
    questionText: 'Ṣe o fẹ gba imọran idẹkun iba nipa lilo ọna yii?',
    options: ['Bẹẹni', 'Bẹẹkọ'],
    ttsText: 'Ṣe o fẹ gba imọran idẹkun iba nipa lilo ọna yii?',
  ),
];