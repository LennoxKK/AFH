// lib/managers/english_question_manager.dart - COMPLETE FIXED FILE

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/english_question.dart';
import '../services/english_tts_service.dart';
import '../services/english_asr_service.dart';
import '../services/english_question_service.dart';
import '../utils/text_normalizer.dart';
import '../utils/string_matcher.dart';
import '../models/survey_submission.dart';

class EnglishQuestionManager {
  final EnglishTTSService _ttsService;
  final EnglishASRService _asrService;
  final EnglishQuestionService _questionService;

  List<EnglishQuestion> _questions = [];
  int _currentQuestionIndex = 0;
  int _currentDiseaseId = -1;

  final StreamController<EnglishQuestion> _currentQuestionController;
  final StreamController<bool> _autoPlayController;
  final StreamController<String> _userAnswerController;
  final StreamController<bool> _isProcessingAnswerController;
  final StreamController<bool> _isLoadingController;

  final Map<int, List<UserAnswer>> _diseaseAnswers = {};
  final StreamController<List<UserAnswer>> _answersController;
  final StreamController<int> _diseaseChangeController;

  bool _autoPlayEnabled = true;
  bool _isProcessingAnswer = false;
  bool _isLoading = false;
  bool _isDisposed = false;

  static const String _questionsCacheKey = 'english_questions_cache';
  static const int _cacheDurationHours = 24;
  late SharedPreferences _prefs;

  EnglishQuestionManager()
    : _ttsService = EnglishTTSService(),
      _asrService = EnglishASRService(),
      _questionService = EnglishQuestionService(),
      _currentQuestionController =
          StreamController<EnglishQuestion>.broadcast(),
      _autoPlayController = StreamController<bool>.broadcast(),
      _userAnswerController = StreamController<String>.broadcast(),
      _isProcessingAnswerController = StreamController<bool>.broadcast(),
      _isLoadingController = StreamController<bool>.broadcast(),
      _answersController = StreamController<List<UserAnswer>>.broadcast(),
      _diseaseChangeController = StreamController<int>.broadcast() {
    _initCache();
  }

  Future<void> _initCache() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Cache initialization failed: $e');
      }
    }
  }

  Map<String, dynamic> _englishQuestionToJson(EnglishQuestion question) {
    return {
      'id': question.id,
      'disease_id': question.diseaseId,
      'question_text': question.questionText,
      'order': question.order,
      'is_active': question.isActive,
      'choices': question.choices
          .map((choice) => _questionChoiceToJson(choice))
          .toList(),
    };
  }

  Map<String, dynamic> _questionChoiceToJson(QuestionChoice choice) {
    return {
      'id': choice.id,
      'question_id': choice.questionId,
      'choice_text': choice.choiceText,
      'choice_order': choice.choiceOrder,
    };
  }

  Map<String, dynamic> _createCacheEntry(List<EnglishQuestion> questions) {
    return {
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'questions': questions.map((q) => _englishQuestionToJson(q)).toList(),
    };
  }

  Future<void> _saveQuestionsToCache(
    int diseaseId,
    List<EnglishQuestion> questions,
  ) async {
    try {
      if (_isDisposed || questions.isEmpty) return;

      final cacheKey = '$_questionsCacheKey$diseaseId';
      final cacheEntry = _createCacheEntry(questions);
      await _prefs.setString(cacheKey, jsonEncode(cacheEntry));

      if (kDebugMode) {
        print('💾 Cached ${questions.length} questions for disease $diseaseId');
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error saving to cache: $e');
      }
    }
  }

  List<EnglishQuestion>? _loadQuestionsFromCache(int diseaseId) {
    try {
      final cacheKey = '$_questionsCacheKey$diseaseId';
      final cachedData = _prefs.getString(cacheKey);

      if (cachedData == null) return null;

      final cacheEntry = jsonDecode(cachedData) as Map<String, dynamic>;
      final timestamp = cacheEntry['timestamp'] as int;
      final now = DateTime.now().millisecondsSinceEpoch;

      final hoursSinceCache = (now - timestamp) / (1000 * 60 * 60);
      if (hoursSinceCache > _cacheDurationHours) {
        if (kDebugMode) {
          print(
            '🗑️ Cache expired for disease $diseaseId ($hoursSinceCache hours old)',
          );
        }
        _prefs.remove(cacheKey);
        return null;
      }

      final questionsJson = cacheEntry['questions'] as List<dynamic>;
      final questions = questionsJson
          .map((qJson) => EnglishQuestion.fromJson(qJson))
          .toList();

      if (kDebugMode) {
        print(
          '📂 Loaded ${questions.length} cached questions for disease $diseaseId',
        );
      }

      return questions;
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error loading from cache: $e');
      }
      return null;
    }
  }

  bool _validateQuestions(List<EnglishQuestion> questions) {
    if (questions.isEmpty) return false;

    for (final question in questions) {
      if (question.id == null ||
          question.questionText.isEmpty ||
          question.choices.isEmpty ||
          question.order == null) {
        if (kDebugMode) {
          print(
            '🚨 Invalid question data: ID=${question.id}, Text=${question.questionText}, Choices=${question.choices.length}',
          );
        }
        return false;
      }
    }

    return true;
  }

  void _safeAddToStream<T>(StreamController<T> controller, T value) {
    if (_isDisposed || controller.isClosed) {
      if (kDebugMode) {
        print(
          '🚫 Stream operation blocked: disposed=$_isDisposed, closed=${controller.isClosed}',
        );
      }
      return;
    }

    if (value == null && controller == _currentQuestionController) {
      if (kDebugMode) {
        print('🚫 Prevented null value in currentQuestionStream');
      }
      return;
    }

    try {
      controller.add(value);
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error adding to stream: $e');
      }
    }
  }

  bool get autoPlayEnabled => _autoPlayEnabled;
  bool get isSpeechAvailable => !_isDisposed;

  Future<void> speakText(String text) async {
    if (_isDisposed || text.isEmpty) return;

    try {
      await _ttsService.speak(text);
    } catch (e) {
      if (kDebugMode) {
        print('🚨 TTS Error in speakText: $e');
      }
    }
  }

  Future<void> navigateToNextUnanswered() async {
    if (_isDisposed || _questions.isEmpty) return;

    await stop();

    int nextUnansweredIndex = -1;
    for (int i = _currentQuestionIndex + 1; i < _questions.length; i++) {
      if (!isQuestionAnswered(i)) {
        nextUnansweredIndex = i;
        break;
      }
    }

    if (nextUnansweredIndex == -1) {
      for (int i = 0; i < _questions.length; i++) {
        if (!isQuestionAnswered(i)) {
          nextUnansweredIndex = i;
          break;
        }
      }
    }

    if (nextUnansweredIndex == -1) {
      if (_currentQuestionIndex < _questions.length - 1) {
        nextUnansweredIndex = _currentQuestionIndex + 1;
      } else {
        return;
      }
    }

    _currentQuestionIndex = nextUnansweredIndex;
    _safeAddToStream(_currentQuestionController, currentQuestion!);
    _safeAddToStream(_userAnswerController, '');
    _asrService.resetTranscription();

    if (_autoPlayEnabled) {
      await _playCurrentQuestion();
    }
  }

  Future<void> handleOptionSelectionWithConfirmation(String option) async {
    if (_isDisposed || _isProcessingAnswer || currentQuestion == null) return;

    _isProcessingAnswer = true;
    _safeAddToStream(_isProcessingAnswerController, true);

    try {
      _safeAddToStream(_userAnswerController, 'Selected: $option');

      if (_autoPlayEnabled && isSpeechAvailable) {
        await speakText('You selected: $option');
      }

      await Future.delayed(const Duration(milliseconds: 10000));

      _addUserAnswer(option);

      if (!_isDisposed) {
        await navigateToNextUnanswered();
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error in option selection: $e');
      }
    } finally {
      _isProcessingAnswer = false;
      _safeAddToStream(_isProcessingAnswerController, false);
    }
  }

  EnglishQuestion? getQuestionByIndex(int index) {
    if (_isDisposed || index < 0 || index >= _questions.length) return null;
    return _questions[index];
  }

  List<int> getUnansweredQuestionIndices() {
    if (_isDisposed) return [];

    List<int> unanswered = [];
    for (int i = 0; i < _questions.length; i++) {
      if (!isQuestionAnswered(i)) {
        unanswered.add(i);
      }
    }
    return unanswered;
  }

  Stream<int> get diseaseChangeStream => _diseaseChangeController.stream;
  Stream<EnglishQuestion> get currentQuestionStream =>
      _currentQuestionController.stream;
  Stream<bool> get autoPlayStream => _autoPlayController.stream;
  Stream<bool> get isPlayingStream => _ttsService.isPlayingStream;
  Stream<bool> get isLoadingStream => _ttsService.isLoadingStream;
  Stream<String> get userAnswerStream => _userAnswerController.stream;
  Stream<bool> get isProcessingAnswerStream =>
      _isProcessingAnswerController.stream;
  Stream<bool> get isRecordingStream => _asrService.isRecordingStream;
  Stream<String> get transcriptionStream => _asrService.transcriptionStream;
  Stream<bool> get asrLoadingStream => _asrService.isLoadingStream;
  Stream<bool> get questionsLoadingStream => _isLoadingController.stream;
  Stream<List<UserAnswer>> get answersStream => _answersController.stream;

  List<UserAnswer> get userAnswers =>
      _isDisposed ? [] : (_diseaseAnswers[_currentDiseaseId] ?? []);
  bool get areAllQuestionsAnswered =>
      _isDisposed ? false : userAnswers.length >= _questions.length;
  int get currentDiseaseId => _currentDiseaseId;
  EnglishQuestion? get currentQuestion => _isDisposed
      ? null
      : (_questions.isNotEmpty ? _questions[_currentQuestionIndex] : null);
  bool get isProcessingAnswer => _isProcessingAnswer;
  bool get hasQuestions => _isDisposed ? false : _questions.isNotEmpty;
  int get totalQuestions => _isDisposed ? 0 : _questions.length;
  int get currentQuestionNumber => _isDisposed ? 0 : _currentQuestionIndex + 1;
  bool get isDisposed => _isDisposed;
  List<EnglishQuestion> get questions =>
      _isDisposed ? [] : List.from(_questions);

  Future<Map<String, dynamic>> submitAndNavigate(
    EnglishQuestionService questionService,
  ) async {
    if (_isDisposed || _diseaseAnswers[_currentDiseaseId] == null) {
      return {'success': false, 'message': 'No answers to submit'};
    }

    try {
      final answersToSubmit = getSubmissionAnswers();

      if (answersToSubmit.isEmpty) {
        return {
          'success': false,
          'message': 'Please answer at least one question',
        };
      }

      final response = await questionService.submitSurveyAnswers(
        diseaseId: _currentDiseaseId,
        answers: answersToSubmit,
      );

      if (response == null) {
        return {'success': false, 'message': 'Failed to submit survey'};
      }

      if (response.success) {
        if (kDebugMode) {
          print(
            '✅ Survey submitted successfully for disease $_currentDiseaseId',
          );
        }

        clearAnswers();

        return {
          'success': true,
          'message': response.message ?? 'Survey submitted successfully',
        };
      } else {
        return {
          'success': false,
          'message': response.message ?? 'Submission failed on server',
        };
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error during submission: $e');
      }
      return {'success': false, 'message': 'Error submitting survey: $e'};
    }
  }

  // REPLACE the initialize method in EnglishQuestionManager (around line 315)

  Future<void> initialize(int diseaseId) async {
    if (_isDisposed) {
      throw StateError('Manager disposed - create a new instance');
    }

    _questions = [];
    _currentQuestionIndex = 0;
    _isProcessingAnswer = false;
    _isLoading = false;

    _setLoading(true);

    try {
      await _asrService.initialize();

      _asrService.transcriptionStream.listen(
        _handleTranscription,
        onError: (error) {
          if (kDebugMode && !_isDisposed) {
            print('🚨 ASR transcription error: $error');
          }
        },
      );

      // FIX: AWAIT the question loading to complete before proceeding
      await _loadQuestions(diseaseId);

      if (_isDisposed) return;

      _currentDiseaseId = diseaseId;
      _safeAddToStream(_diseaseChangeController, diseaseId);

      // FIX: Add null check and ensure questions are loaded
      if (_questions.isNotEmpty && currentQuestion != null) {
        _currentQuestionIndex = 0;
        _safeAddToStream(_currentQuestionController, currentQuestion!);
        _safeAddToStream(_userAnswerController, '');
        _asrService.resetTranscription();

        final answers = List<UserAnswer>.from(userAnswers);
        _safeAddToStream(_answersController, answers);

        if (kDebugMode) {
          print(
            '✅ Successfully emitted initial question: ${currentQuestion!.questionText}',
          );
        }

        if (_autoPlayEnabled && !_isDisposed) {
          await _playCurrentQuestion();
        }
      } else {
        // FIX: If no questions loaded, ensure we have fallback
        await _ensureQuestionsAvailable(diseaseId);
        if (_questions.isNotEmpty && currentQuestion != null) {
          _safeAddToStream(_currentQuestionController, currentQuestion!);
        } else {
          throw Exception('No questions available for disease $diseaseId');
        }
      }
    } catch (e) {
      if (!_isDisposed) {
        print(
          '🚨 Error initializing English Question Manager for disease $diseaseId: $e',
        );
        // FIX: Ensure we always have a question to display, even if it's fallback
        await _ensureQuestionsAvailable(diseaseId);
        if (_questions.isNotEmpty && currentQuestion != null) {
          _safeAddToStream(_currentQuestionController, currentQuestion!);
        }
      }
    } finally {
      _setLoading(false);
    }
  }
  // UPDATE the _ensureQuestionsAvailable method (around line 360)

  Future<void> _ensureQuestionsAvailable(int diseaseId) async {
    if (_questions.isNotEmpty) return;

    await _loadMockQuestions(diseaseId);

    // FIX: Ensure we emit the question after loading mock questions
    if (_questions.isNotEmpty && !_isDisposed && currentQuestion != null) {
      _currentQuestionIndex = 0;
      _safeAddToStream(_currentQuestionController, currentQuestion!);
      _safeAddToStream(_userAnswerController, '');
      final answers = List<UserAnswer>.from(userAnswers);
      _safeAddToStream(_answersController, answers);

      if (kDebugMode) {
        print('✅ Emitted fallback question: ${currentQuestion!.questionText}');
      }
    } else if (!_isDisposed) {
      _createEmergencyFallbackQuestion(diseaseId);
    }
  }
  // UPDATE the _createEmergencyFallbackQuestion method (around line 380)

  void _createEmergencyFallbackQuestion(int diseaseId) {
    _questions = [
      EnglishQuestion(
        id: 999,
        diseaseId: diseaseId,
        questionText:
            "Survey questions are temporarily unavailable. Please try again later.",
        order: 1,
        isActive: true,
        choices: [
          QuestionChoice(
            id: 999,
            questionId: 999,
            choiceText: "OK",
            choiceOrder: 1,
          ),
        ],
      ),
    ];

    // FIX: Ensure we emit the emergency question
    if (!_isDisposed && currentQuestion != null) {
      _currentQuestionIndex = 0;
      _safeAddToStream(_currentQuestionController, currentQuestion!);
      _safeAddToStream(_userAnswerController, '');
      final answers = List<UserAnswer>.from(userAnswers);
      _safeAddToStream(_answersController, answers);

      if (kDebugMode) {
        print('✅ Emitted emergency fallback question');
      }
    }
  }

  Future<void> _loadQuestions(int diseaseId) async {
    List<EnglishQuestion>? loadedQuestions;

    loadedQuestions = _loadQuestionsFromCache(diseaseId);

    if (loadedQuestions == null) {
      try {
        if (kDebugMode) {
          print('🌐 Fetching questions from API for disease $diseaseId');
        }

        final response = await _questionService.getDiseaseQuestions(diseaseId);

        if (_isDisposed) return;

        if (response != null &&
            response.success &&
            response.data.questions.isNotEmpty) {
          loadedQuestions = response.data.questions;

          if (_validateQuestions(loadedQuestions!)) {
            await _saveQuestionsToCache(diseaseId, loadedQuestions!);
          } else {
            if (kDebugMode) {
              print('🚨 API returned invalid questions, not caching');
            }
          }
        } else {
          if (kDebugMode) {
            print('⚠️ API returned empty response, using fallback');
          }
        }
      } catch (e) {
        if (!_isDisposed) {
          print(
            '🚨 Error loading questions from API for disease $diseaseId: $e',
          );
        }
      }
    }

    if (loadedQuestions == null || loadedQuestions.isEmpty) {
      if (kDebugMode) {
        print('🔄 Falling back to mock questions for disease $diseaseId');
      }
      await _loadMockQuestions(diseaseId);
      return;
    }

    if (!_isDisposed) {
      loadedQuestions.sort((a, b) => a.order.compareTo(b.order));

      if (!_validateQuestions(loadedQuestions)) {
        if (kDebugMode) {
          print('🚨 Loaded questions failed validation, using mock questions');
        }
        await _loadMockQuestions(diseaseId);
        return;
      }

      _questions = loadedQuestions;

      if (kDebugMode) {
        print(
          '✅ Successfully loaded ${_questions.length} questions for disease $diseaseId',
        );
      }
    }
  }

  Future<void> _loadMockQuestions(int diseaseId) async {
    await Future.delayed(Duration(milliseconds: 500));
    if (_isDisposed) return;

    try {
      List<EnglishQuestion> mockQuestions = [];

      switch (diseaseId) {
        case 1:
          mockQuestions = [
            EnglishQuestion(
              id: 1,
              diseaseId: 1,
              questionText: "Have you experienced fever in the last 48 hours?",
              order: 1,
              isActive: true,
              choices: [
                QuestionChoice(
                  id: 1,
                  questionId: 1,
                  choiceText: "Yes",
                  choiceOrder: 1,
                ),
                QuestionChoice(
                  id: 2,
                  questionId: 1,
                  choiceText: "No",
                  choiceOrder: 2,
                ),
              ],
            ),
            EnglishQuestion(
              id: 2,
              diseaseId: 1,
              questionText: "Do you have headache or body aches?",
              order: 2,
              isActive: true,
              choices: [
                QuestionChoice(
                  id: 3,
                  questionId: 2,
                  choiceText: "Yes",
                  choiceOrder: 1,
                ),
                QuestionChoice(
                  id: 4,
                  questionId: 2,
                  choiceText: "No",
                  choiceOrder: 2,
                ),
              ],
            ),
          ];
          break;
        case 2:
          mockQuestions = [
            EnglishQuestion(
              id: 1,
              diseaseId: 2,
              questionText: "Have you had watery diarrhea recently?",
              order: 1,
              isActive: true,
              choices: [
                QuestionChoice(
                  id: 1,
                  questionId: 1,
                  choiceText: "Yes",
                  choiceOrder: 1,
                ),
                QuestionChoice(
                  id: 2,
                  questionId: 1,
                  choiceText: "No",
                  choiceOrder: 2,
                ),
              ],
            ),
            EnglishQuestion(
              id: 2,
              diseaseId: 2,
              questionText: "Are you feeling dehydrated or very thirsty?",
              order: 2,
              isActive: true,
              choices: [
                QuestionChoice(
                  id: 3,
                  questionId: 2,
                  choiceText: "Yes",
                  choiceOrder: 1,
                ),
                QuestionChoice(
                  id: 4,
                  questionId: 2,
                  choiceText: "No",
                  choiceOrder: 2,
                ),
              ],
            ),
          ];
          break;
        case 3:
          mockQuestions = [
            EnglishQuestion(
              id: 1,
              diseaseId: 3,
              questionText: "Have you been working in direct sunlight?",
              order: 1,
              isActive: true,
              choices: [
                QuestionChoice(
                  id: 1,
                  questionId: 1,
                  choiceText: "Yes",
                  choiceOrder: 1,
                ),
                QuestionChoice(
                  id: 2,
                  questionId: 1,
                  choiceText: "No",
                  choiceOrder: 2,
                ),
              ],
            ),
            EnglishQuestion(
              id: 2,
              diseaseId: 3,
              questionText: "Are you experiencing dizziness or nausea?",
              order: 2,
              isActive: true,
              choices: [
                QuestionChoice(
                  id: 3,
                  questionId: 2,
                  choiceText: "Yes",
                  choiceOrder: 1,
                ),
                QuestionChoice(
                  id: 4,
                  questionId: 2,
                  choiceText: "No",
                  choiceOrder: 2,
                ),
              ],
            ),
          ];
          break;
        default:
          mockQuestions = [];
      }

      if (mockQuestions.isNotEmpty && _validateQuestions(mockQuestions)) {
        _questions = mockQuestions;
        await _saveQuestionsToCache(diseaseId, mockQuestions);

        if (kDebugMode) {
          print(
            '✅ Loaded ${mockQuestions.length} mock questions for disease $diseaseId',
          );
        }
      } else {
        throw Exception(
          'Mock questions generation failed for disease $diseaseId',
        );
      }
    } catch (e) {
      if (!_isDisposed) {
        print('🚨 Error in mock questions: $e');
        _questions = [];
      }
    }
  }

  // FIX: Explicit type casting for List<UserAnswer>
  void _addUserAnswer(String answerText) {
    if (_isDisposed || currentQuestion == null) return;

    final userAnswer = UserAnswer(
      questionId: currentQuestion!.id,
      questionText: currentQuestion!.questionText,
      answerText: answerText,
      diseaseId: _currentDiseaseId,
    );

    if (!_diseaseAnswers.containsKey(_currentDiseaseId)) {
      _diseaseAnswers[_currentDiseaseId] = [];
    }

    _diseaseAnswers[_currentDiseaseId]!.removeWhere(
      (answer) => answer.questionId == currentQuestion!.id,
    );
    _diseaseAnswers[_currentDiseaseId]!.add(userAnswer);

    // FIX: Explicit type casting
    final answersList = List<UserAnswer>.from(userAnswers);
    _safeAddToStream(_answersController, answersList);

    if (kDebugMode) {
      print(
        '✅ Added answer for disease $_currentDiseaseId: Q${currentQuestion!.id} - "$answerText"',
      );
    }
  }

  List<Answer> getSubmissionAnswers() {
    return _isDisposed
        ? []
        : userAnswers.map((userAnswer) {
            return Answer(
              questionId: userAnswer.questionId,
              answerText: userAnswer.answerText,
            );
          }).toList();
  }

  // FIX: Explicit type casting for empty list
  void clearAnswers() {
    if (!_isDisposed && _diseaseAnswers.containsKey(_currentDiseaseId)) {
      _diseaseAnswers[_currentDiseaseId]!.clear();
      _safeAddToStream<List<UserAnswer>>(_answersController, <UserAnswer>[]);
    }
  }

  // FIX: Explicit type casting for empty list
  void clearAllAnswers() {
    if (!_isDisposed) {
      _diseaseAnswers.clear();
      _safeAddToStream<List<UserAnswer>>(_answersController, <UserAnswer>[]);
    }
  }

  List<UserAnswer> getAnswersForDisease(int diseaseId) {
    return _isDisposed ? [] : (_diseaseAnswers[diseaseId] ?? []);
  }

  Future<void> _processVoiceAnswer(String transcription) async {
    if (_isDisposed || _isProcessingAnswer || currentQuestion == null) return;

    _isProcessingAnswer = true;
    _safeAddToStream(_isProcessingAnswerController, true);
    _safeAddToStream(_userAnswerController, transcription);

    if (kDebugMode) {
      print('🎯 Processing voice answer: $transcription');
    }

    try {
      final cleanedTranscription = _cleanTranscription(transcription);

      if (cleanedTranscription.isEmpty) {
        _showEmptyVoiceFeedback();
        return;
      }

      final matchedOption = _findBestMatch(
        cleanedTranscription,
        currentQuestion!.options,
      );

      if (matchedOption != null) {
        _addUserAnswer(matchedOption);
        _safeAddToStream(_userAnswerController, 'Selected: $matchedOption');

        await Future.delayed(const Duration(milliseconds: 1500));
        if (!_isDisposed) await nextQuestion();
      } else {
        _safeAddToStream(
          _userAnswerController,
          'No match found. Please try again.',
        );
        if (!_isDisposed) {
          Future.delayed(Duration(seconds: 2), () {
            _safeAddToStream(_userAnswerController, '');
          });
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error processing voice answer: $e');
      }
      _safeAddToStream(
        _userAnswerController,
        'Error processing voice. Please try again.',
      );
      if (!_isDisposed) {
        Future.delayed(Duration(seconds: 2), () {
          _safeAddToStream(_userAnswerController, '');
        });
      }
    } finally {
      _isProcessingAnswer = false;
      _safeAddToStream(_isProcessingAnswerController, false);
    }
  }

  Future<void> handleButtonAnswer(String answer) async {
    if (_isDisposed || _isProcessingAnswer || currentQuestion == null) return;

    _isProcessingAnswer = true;
    _safeAddToStream(_isProcessingAnswerController, true);
    _safeAddToStream(_userAnswerController, answer);

    _addUserAnswer(answer);

    await Future.delayed(const Duration(milliseconds: 1000));
    if (!_isDisposed) await nextQuestion();

    _isProcessingAnswer = false;
    _safeAddToStream(_isProcessingAnswerController, false);
  }

  void _setLoading(bool loading) {
    if (_isDisposed) return;
    _isLoading = loading;
    _safeAddToStream(_isLoadingController, loading);
  }

  void _handleTranscription(String transcription) {
    if (_isDisposed) return;

    if (transcription.isNotEmpty) {
      _processVoiceAnswer(transcription);
    } else {
      _showEmptyVoiceFeedback();
    }
  }

  void _showEmptyVoiceFeedback() {
    _safeAddToStream(
      _userAnswerController,
      'No speech detected. Please try again.',
    );
    if (!_isDisposed) {
      Future.delayed(Duration(seconds: 2), () {
        _safeAddToStream(_userAnswerController, '');
      });
    }
  }

  String? _findBestMatch(String transcription, List<String> options) {
    return StringMatcher.findBestMatchSafe(
      transcription,
      options,
      threshold: 0.8,
    );
  }

  String _cleanTranscription(String transcription) {
    return TextNormalizer.normalizeForComparison(
      transcription,
    ).replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  Future<void> startVoiceInput() async {
    if (_isDisposed || _isProcessingAnswer || currentQuestion == null) return;
    await _asrService.startListening(maxDurationSeconds: 5);
  }

  Future<void> stopVoiceInput() async {
    if (!_isDisposed) await _asrService.stopListening();
  }

  Future<void> stop() async {
    if (!_isDisposed) {
      await _ttsService.stop();
      await _asrService.stopListening();
    }
  }

  Future<void> nextQuestion() async {
    if (_isDisposed) return;

    await stop();

    if (_currentQuestionIndex < _questions.length - 1) {
      _currentQuestionIndex++;
      _safeAddToStream(_currentQuestionController, currentQuestion!);
      _safeAddToStream(_userAnswerController, '');
      _asrService.resetTranscription();

      if (_autoPlayEnabled) {
        await _playCurrentQuestion();
      }
    }
  }

  Future<void> previousQuestion() async {
    if (_isDisposed) return;

    await stop();

    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      _safeAddToStream(_currentQuestionController, currentQuestion!);
      _safeAddToStream(_userAnswerController, '');
      _asrService.resetTranscription();

      if (_autoPlayEnabled) {
        await _playCurrentQuestion();
      }
    }
  }

  bool isQuestionAnswered(int questionIndex) {
    if (_isDisposed || questionIndex < 0 || questionIndex >= _questions.length)
      return false;
    final questionId = _questions[questionIndex].id;
    return userAnswers.any((answer) => answer.questionId == questionId);
  }

  Future<void> navigateToQuestion(int questionIndex) async {
    if (_isDisposed || questionIndex < 0 || questionIndex >= _questions.length)
      return;

    await stop();
    _currentQuestionIndex = questionIndex;
    _safeAddToStream(_currentQuestionController, currentQuestion!);
    _safeAddToStream(_userAnswerController, '');
    _asrService.resetTranscription();

    if (_autoPlayEnabled) {
      await _playCurrentQuestion();
    }
  }

  Future<void> _playCurrentQuestion() async {
    if (!_isDisposed && currentQuestion != null) {
      await _ttsService.speak(currentQuestion!.ttsText);
    }
  }

  Future<void> replayCurrentQuestion() async {
    await _playCurrentQuestion();
  }

  void toggleAutoPlay() {
    if (_isDisposed) return;
    _autoPlayEnabled = !_autoPlayEnabled;
    _safeAddToStream(_autoPlayController, _autoPlayEnabled);
  }

  Future<void> clearCache() async {
    try {
      final keys = _prefs.getKeys().where(
        (key) => key.startsWith(_questionsCacheKey),
      );
      for (final key in keys) {
        await _prefs.remove(key);
      }
      if (kDebugMode) {
        print('🧹 Cleared all question caches');
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error clearing cache: $e');
      }
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;

    await _ttsService.dispose();
    await _asrService.dispose();

    final controllers = [
      _currentQuestionController,
      _autoPlayController,
      _userAnswerController,
      _isProcessingAnswerController,
      _isLoadingController,
      _answersController,
      _diseaseChangeController,
    ];

    for (final controller in controllers) {
      if (!controller.isClosed) {
        controller.close();
      }
    }

    _questions.clear();
    _diseaseAnswers.clear();
    _currentQuestionIndex = 0;
    _currentDiseaseId = -1;
  }
}
