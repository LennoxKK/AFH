// lib/managers/questions_manager.dart - FIXED: Hands-Free Auto-Recording + State Synchronization

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/yoruba_questions.dart';
import '../services/tts_service.dart';
import '../services/asr_service.dart';
import '../services/yoruba_question_service.dart';
import '../utils/text_normalizer.dart';
import '../utils/string_matcher.dart';

// NEW: Hands-free mode options
enum HandsFreeMode {
  off, // Manual recording only
  autoRecord, // Auto-start recording after question
  fullyAutomatic, // Auto-record + auto-proceed on match
}

// NEW: Question timing data
class QuestionTiming {
  final int questionId;
  final DateTime startTime;
  DateTime? endTime;

  QuestionTiming({
    required this.questionId,
    required this.startTime,
    this.endTime,
  });

  Duration? get duration =>
      endTime != null ? endTime!.difference(startTime) : null;
}

class QuestionManager {
  final TTSService _ttsService = TTSService();
  final ASRService _asrService = ASRService();
  final YorubaQuestionService _questionService = YorubaQuestionService();

  final List<YorubaQuestion> _questions;
  int _currentQuestionIndex = 0;
  int _currentDiseaseId = -1;

  // NEW: Hands-free mode control (defaults to fully automatic)
  HandsFreeMode _handsFreeMode = HandsFreeMode.fullyAutomatic;

  // NEW: Timing tracking
  DateTime? _surveyStartTime;
  DateTime? _surveyEndTime;
  final Map<int, QuestionTiming> _questionTimings = {};
  QuestionTiming? _currentQuestionTiming;

  // ASR processing flag
  bool _isAsrActive = false;

  // Answer tracking
  final Map<int, List<YorubaAnswer>> _diseaseAnswers = {};

  // Stream controllers
  final StreamController<YorubaQuestion> _currentQuestionController =
      StreamController<YorubaQuestion>.broadcast();
  final StreamController<bool> _autoPlayController =
      StreamController<bool>.broadcast();
  final StreamController<bool> _apiHealthController =
      StreamController<bool>.broadcast();
  final StreamController<String> _userAnswerController =
      StreamController<String>.broadcast();
  final StreamController<bool> _isProcessingAnswerController =
      StreamController<bool>.broadcast();
  final StreamController<List<YorubaAnswer>> _answersController =
      StreamController<List<YorubaAnswer>>.broadcast();

  // NEW: Hands-free mode stream
  final StreamController<HandsFreeMode> _handsFreeModeController =
      StreamController<HandsFreeMode>.broadcast();

  // NEW: Timing streams
  final StreamController<Duration?> _currentQuestionTimeController =
      StreamController<Duration?>.broadcast();
  final StreamController<Duration?> _totalSurveyTimeController =
      StreamController<Duration?>.broadcast();

  // TTS cache for duplicate prevention
  final Map<String, Map<String, dynamic>> _spokenTextCache = {};

  bool _autoPlayEnabled = true;
  bool _apiHealthy = false;
  bool _isProcessingAnswer = false;
  bool _isDisposed = false;

  QuestionManager(this._questions);

  // Streams
  Stream<YorubaQuestion> get currentQuestionStream =>
      _currentQuestionController.stream;
  Stream<bool> get autoPlayStream => _autoPlayController.stream;
  Stream<bool> get isPlayingStream => _ttsService.isPlayingStream;
  Stream<bool> get isLoadingStream => _ttsService.isLoadingStream;
  Stream<bool> get apiHealthStream => _apiHealthController.stream;
  Stream<String> get userAnswerStream => _userAnswerController.stream;
  Stream<bool> get isProcessingAnswerStream =>
      _isProcessingAnswerController.stream;
  Stream<bool> get isRecordingStream => _asrService.isRecordingStream;
  Stream<String> get transcriptionStream => _asrService.transcriptionStream;
  Stream<bool> get asrLoadingStream => _asrService.isLoadingStream;
  Stream<List<YorubaAnswer>> get answersStream => _answersController.stream;

  // NEW: Hands-free and timing streams with initial data
  Stream<HandsFreeMode> get handsFreeModeStream =>
      _handsFreeModeController.stream;
  Stream<Duration?> get currentQuestionTimeStream =>
      _currentQuestionTimeController.stream;
  Stream<Duration?> get totalSurveyTimeStream =>
      _totalSurveyTimeController.stream;

  // Getters
  YorubaQuestion get currentQuestion => _questions[_currentQuestionIndex];
  List<YorubaAnswer> get userAnswers =>
      _diseaseAnswers[_currentDiseaseId] ?? [];
  bool get isApiHealthy => _apiHealthy;
  bool get isProcessingAnswer => _isProcessingAnswer;
  bool get areAllQuestionsAnswered => userAnswers.length >= _questions.length;
  int get currentDiseaseId => _currentDiseaseId;
  int get totalQuestions => _questions.length;
  int get currentQuestionNumber => _currentQuestionIndex + 1;
  bool get isDisposed => _isDisposed;
  List<YorubaQuestion> get questions => List.from(_questions);

  // NEW: Hands-free and timing getters
  HandsFreeMode get handsFreeMode => _handsFreeMode;
  Duration? get currentQuestionDuration => _currentQuestionTiming?.duration;
  Duration? get totalSurveyDuration {
    if (_surveyStartTime == null) return null;
    final endTime = _surveyEndTime ?? DateTime.now();
    return endTime.difference(_surveyStartTime!);
  }

  int getAnsweredQuestionsCount() {
    if (_isDisposed || _currentDiseaseId == -1) return 0;
    return userAnswers.length;
  }

  // ============================================================================
  // STATE VALIDATION HELPERS
  // ============================================================================

  // NEW: Helper to validate if voice input can be started
  bool get _canStartVoiceInput {
    return !_isDisposed && _apiHealthy && !_isProcessingAnswer && !_isAsrActive;
  }

  // NEW: Check if should auto-record after question
  bool get _shouldAutoRecord {
    return _handsFreeMode == HandsFreeMode.autoRecord ||
        _handsFreeMode == HandsFreeMode.fullyAutomatic;
  }

  // NEW: Check if should auto-proceed after match
  bool get _shouldAutoProceed {
    return _handsFreeMode == HandsFreeMode.fullyAutomatic;
  }

  // ============================================================================
  // TIMING MANAGEMENT
  // ============================================================================

  // NEW: Start tracking question time
  void _startQuestionTimer() {
    _currentQuestionTiming = QuestionTiming(
      questionId: currentQuestion.id,
      startTime: DateTime.now(),
    );

    // Start survey timer on first question
    if (_surveyStartTime == null) {
      _surveyStartTime = DateTime.now();
    }

    // Emit initial state
    _currentQuestionTimeController.add(null);
    _emitTimingUpdates();
  }

  // NEW: Stop tracking question time
  void _stopQuestionTimer() {
    if (_currentQuestionTiming != null) {
      _currentQuestionTiming!.endTime = DateTime.now();
      _questionTimings[currentQuestion.id] = _currentQuestionTiming!;
      _currentQuestionTimeController.add(_currentQuestionTiming!.duration);
    }
  }

  // NEW: Emit timing updates (called periodically)
  void _emitTimingUpdates() {
    if (_isDisposed) return;

    // Emit current question time
    if (_currentQuestionTiming != null &&
        _currentQuestionTiming!.endTime == null) {
      final currentDuration = DateTime.now().difference(
        _currentQuestionTiming!.startTime,
      );
      _currentQuestionTimeController.add(currentDuration);
    }

    // Emit total survey time
    if (_surveyStartTime != null) {
      _totalSurveyTimeController.add(totalSurveyDuration);
    }
  }

  // NEW: Start periodic timing updates
  Timer? _timingUpdateTimer;
  void _startTimingUpdates() {
    _timingUpdateTimer?.cancel();
    _timingUpdateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _emitTimingUpdates();
    });
  }

  // ============================================================================
  // HANDS-FREE MODE MANAGEMENT
  // ============================================================================

  // NEW: Toggle hands-free mode
  void setHandsFreeMode(HandsFreeMode mode) {
    if (!_isDisposed) {
      _handsFreeMode = mode;
      _handsFreeModeController.add(_handsFreeMode);

      if (kDebugMode) {
        print('🤖 Hands-free mode changed to: $_handsFreeMode');
      }
    }
  }

  // ============================================================================
  // TTS WITH CACHING AND AUTO-RECORD TRIGGER
  // ============================================================================

  String _generateCacheKey(String text, String language) {
    return '$language:${text.hashCode}';
  }

  // CRITICAL FIX: Speak with caching and auto-record callback AFTER TTS completion
  // FIXED: Proper state synchronization and error handling for auto-record
  Future<void> _speakWithCaching(
    String text,
    String language, {
    bool triggerAutoRecord = false,
  }) async {
    if (_isDisposed || !_apiHealthy || text.isEmpty) return;

    final cacheKey = _generateCacheKey(text, language);
    final now = DateTime.now();

    // Prevent duplicate speech within 1 second
    if (_spokenTextCache.containsKey(cacheKey)) {
      final lastSpoken = _spokenTextCache[cacheKey]!['timestamp'] as DateTime;
      if (now.difference(lastSpoken).inMilliseconds < 1000) {
        if (kDebugMode) {
          print(
            '🎵 Skipping duplicate speech: ${text.substring(0, text.length.clamp(0, 50))}...',
          );
        }
        return;
      }
    }

    _spokenTextCache[cacheKey] = {
      'text': text,
      'language': language,
      'timestamp': now,
    };

    // Speak and wait for completion
    await _ttsService.speak(text, language);

    if (kDebugMode) {
      print('💬 Spoke: ${text.substring(0, text.length.clamp(0, 50))}...');
    }

    // CRITICAL FIX: Auto-start recording AFTER speech completes with proper error handling
    if (triggerAutoRecord &&
        _shouldAutoRecord &&
        !_isDisposed &&
        !_isProcessingAnswer) {
      // Give TTS service time to release audio resources
      await Future.delayed(const Duration(milliseconds: 500));

      // CRITICAL: Check state again after delay and ensure no race conditions
      if (!_isDisposed &&
          !_isAsrActive &&
          !_isProcessingAnswer &&
          _apiHealthy) {
        if (kDebugMode) {
          print('🎙️ Auto-starting recording after question...');
        }

        try {
          // Set state only AFTER all checks pass and immediately before starting
          _isAsrActive = true;
          await _asrService.startRecording(maxDurationSeconds: 5);

          if (kDebugMode) {
            print('✅ Auto-record started successfully');
          }
        } catch (e) {
          // CRITICAL: Reset state on failure to prevent stuck state
          _isAsrActive = false;
          if (kDebugMode) {
            print('🚨 Auto-record failed: $e');
          }

          // Provide user feedback about the failure
          await _speakYorubaFeedback(
            'Aṣiṣe ni ṣiṣẹ igbanilaaye. Jọwọ tẹ bọtini lati gbiyanju lẹẹkansi.',
          );
        }
      } else {
        if (kDebugMode) {
          print(
            '🎙️ Auto-record skipped due to state: disposed=$_isDisposed, asrActive=$_isAsrActive, processing=$_isProcessingAnswer, apiHealthy=$_apiHealthy',
          );
        }
      }
    }
  }

  void _clearOldCacheEntries() {
    final now = DateTime.now();
    final keysToRemove = <String>[];

    _spokenTextCache.forEach((key, value) {
      final timestamp = value['timestamp'] as DateTime;
      if (now.difference(timestamp).inMinutes > 30) {
        keysToRemove.add(key);
      }
    });

    for (final key in keysToRemove) {
      _spokenTextCache.remove(key);
    }

    if (keysToRemove.isNotEmpty && kDebugMode) {
      print('🧹 Cleared ${keysToRemove.length} old cache entries');
    }
  }

  void _clearTextCache() {
    _spokenTextCache.clear();
    if (kDebugMode) {
      print('🗑️ Cleared all text cache');
    }
  }

  Future<void> speakText(String text, {String language = 'yoruba'}) async {
    await _speakWithCaching(text, language);
  }

  // ============================================================================
  // INITIALIZATION
  // ============================================================================

  Future<void> initialize({int diseaseId = -1}) async {
    if (_isDisposed) return;

    _currentDiseaseId = diseaseId;

    // Clear caches
    _clearTextCache();

    // Initialize TTS
    await _ttsService.init();

    // Check API health
    await _checkApiHealth();

    // Start background caching if API healthy
    if (_apiHealthy) {
      _preloadAllAudio();
    }

    // Setup ASR listener
    _asrService.transcriptionStream.listen(_handleTranscription);

    // Initialize answers list
    if (!_diseaseAnswers.containsKey(_currentDiseaseId)) {
      _diseaseAnswers[_currentDiseaseId] = [];
    }

    // Emit initial state
    _currentQuestionController.add(currentQuestion);
    _answersController.add(userAnswers);
    _handsFreeModeController.add(_handsFreeMode);

    // NEW: Start question timer
    _startQuestionTimer();
    _startTimingUpdates();

    // UPDATED: Auto-play with auto-record trigger
    if (_autoPlayEnabled && _apiHealthy) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!_isDisposed) {
        await _playCurrentQuestion();
      }
    }
  }

  // ============================================================================
  // VOICE INPUT HANDLING
  // ============================================================================

  void _handleTranscription(String transcription) {
    if (_isDisposed || !_isAsrActive) return;

    if (transcription.isNotEmpty) {
      _processVoiceAnswer(transcription);
    } else {
      _showEmptyVoiceFeedback();
    }
  }

  // FIXED: Proper state reset before retry in empty voice feedback
  Future<void> _showEmptyVoiceFeedback() async {
    const feedbackText = 'Ko si ohun iṣọrọ ti a ri. Jọwọ gbiyanju lẹẹkansi.';
    _userAnswerController.add(feedbackText);
    await _speakYorubaFeedback(feedbackText);

    // CRITICAL FIX: Reset processing state before retry
    _isProcessingAnswer = false;
    _isProcessingAnswerController.add(false);

    // CRITICAL FIX: Only restart if still in hands-free mode and ASR is not active
    if (!_isDisposed &&
        !_isAsrActive &&
        _shouldAutoRecord &&
        !_isProcessingAnswer) {
      // Add small delay before restarting to prevent rapid looping
      await Future.delayed(const Duration(milliseconds: 300));

      // Final state check before restarting
      if (!_isDisposed &&
          _shouldAutoRecord &&
          !_isAsrActive &&
          !_isProcessingAnswer) {
        if (kDebugMode) {
          print('🎙️ Restarting listening after empty feedback...');
        }
        await startVoiceInput();
      }
    }
  }

  // FIXED: Comprehensive state management in voice answer processing
  Future<void> _processVoiceAnswer(String transcription) async {
    if (_isDisposed || _isProcessingAnswer || !_isAsrActive) return;

    _isProcessingAnswer = true;
    _isProcessingAnswerController.add(true);
    _userAnswerController.add(transcription);

    if (kDebugMode) {
      print('🎯 Processing voice answer: $transcription');
    }

    try {
      final cleanedTranscription = _cleanTranscription(transcription);

      if (cleanedTranscription.isEmpty) {
        await _showEmptyVoiceFeedback();
        return;
      }

      final matchedOption = _findBestMatch(
        cleanedTranscription,
        currentQuestion.options,
      );

      if (matchedOption != null) {
        // ✅ MATCH FOUND
        if (kDebugMode) {
          print('✅ Matched option: $matchedOption');
        }

        // Tell user what was selected
        final confirmationText = 'O ti yan: $matchedOption';
        _userAnswerController.add(confirmationText);
        await _speakYorubaFeedback(confirmationText);

        // Add the answer
        _addUserAnswer(matchedOption);

        // Deactivate ASR
        _isAsrActive = false;

        // CRITICAL FIX: Auto-proceed in fully automatic mode
        if (!_isDisposed && _shouldAutoProceed) {
          // Wait a moment before proceeding for better UX
          await Future.delayed(const Duration(milliseconds: 800));
          if (!_isDisposed) {
            await navigateToNextUnanswered();
          }
        }
      } else {
        // ❌ NO MATCH
        if (kDebugMode) {
          print('❌ No match for: $transcription');
        }

        // Show what was heard
        final whatHeardText = 'O sọ: "$transcription"';
        _userAnswerController.add(whatHeardText);

        // Build options list
        final optionsText = currentQuestion.options.join(', ');

        // Speak clear feedback with options
        final feedbackText =
            'Ko si ibaramu. $whatHeardText. Awọn aṣayan ni: $optionsText. Jọwó gbiyanju lẹ̀ẹ́kansi.';

        await _speakYorubaFeedback(feedbackText);

        // CRITICAL FIX: Ensure processing flag is reset BEFORE attempting retry
        _isProcessingAnswer = false;
        _isProcessingAnswerController.add(false);

        // CRITICAL FIX: Auto-restart listening with proper state checks
        if (!_isDisposed && _shouldAutoRecord) {
          // Wait for feedback to finish and TTS to release resources
          await Future.delayed(const Duration(milliseconds: 600));

          // Double-check state after delay
          if (!_isDisposed &&
              _shouldAutoRecord &&
              !_isAsrActive &&
              !_isProcessingAnswer) {
            if (kDebugMode) {
              print('🎙️ Listening again for new answer (no match)...');
            }
            await startVoiceInput();
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error processing voice: $e');
      }

      await _speakYorubaFeedback('Aṣiṣe kan waye. Jọwó gbiyanju lẹ̀ẹ́kansi.');

      // CRITICAL FIX: Always reset processing state on error
      _isProcessingAnswer = false;
      _isProcessingAnswerController.add(false);

      if (!_isDisposed &&
          _shouldAutoRecord &&
          !_isAsrActive &&
          !_isProcessingAnswer) {
        await Future.delayed(const Duration(milliseconds: 600));
        if (!_isDisposed &&
            _shouldAutoRecord &&
            !_isAsrActive &&
            !_isProcessingAnswer) {
          if (kDebugMode) {
            print('🎙️ Restarting listening after error...');
          }
          await startVoiceInput();
        }
      }
    } finally {
      // Final safety net to ensure processing flag is reset
      if (_isProcessingAnswer) {
        _isProcessingAnswer = false;
        _isProcessingAnswerController.add(false);
      }
    }
  }

  Future<void> _speakYorubaFeedback(String text) async {
    if (_isDisposed || !_apiHealthy) return;
    await _speakWithCaching(text, 'yoruba');
  }

  String? _findBestMatch(String transcription, List<String> options) {
    return StringMatcher.findBestMatchSafe(
      transcription,
      options,
      threshold: 0.6,
    );
  }

  String _cleanTranscription(String transcription) {
    String cleaned = TextNormalizer.normalizeForComparison(transcription);
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned;
  }

  // ============================================================================
  // ANSWER MANAGEMENT
  // ============================================================================

  void _addUserAnswer(String answerText) {
    if (_isDisposed) return;

    // NEW: Stop question timer
    _stopQuestionTimer();

    final yorubaAnswer = YorubaAnswer(
      questionId: currentQuestion.id,
      questionText: currentQuestion.questionText,
      answerText: answerText,
      diseaseId: _currentDiseaseId,
    );

    if (!_diseaseAnswers.containsKey(_currentDiseaseId)) {
      _diseaseAnswers[_currentDiseaseId] = [];
    }

    // Remove existing answer
    _diseaseAnswers[_currentDiseaseId]!.removeWhere(
      (answer) => answer.questionId == currentQuestion.id,
    );

    // Add new answer
    _diseaseAnswers[_currentDiseaseId]!.add(yorubaAnswer);
    _answersController.add(List<YorubaAnswer>.from(userAnswers));

    if (kDebugMode) {
      print('✅ Answer added: Q${currentQuestion.id} - "$answerText"');
    }

    // Check if survey complete
    if (areAllQuestionsAnswered && _surveyEndTime == null) {
      _surveyEndTime = DateTime.now();
      _emitTimingUpdates();
    }
  }

  // ============================================================================
  // NAVIGATION
  // ============================================================================

  Future<void> navigateToNextUnanswered() async {
    if (_isDisposed || _questions.isEmpty) return;

    // FIXED: Only stop voice input, don't stop TTS completely
    await stopVoiceInput(); // ← Only stop ASR, not TTS

    int nextUnansweredIndex = -1;

    // Find next unanswered
    for (int i = _currentQuestionIndex + 1; i < _questions.length; i++) {
      if (!isQuestionAnswered(i)) {
        nextUnansweredIndex = i;
        break;
      }
    }

    // Look from beginning
    if (nextUnansweredIndex == -1) {
      for (int i = 0; i < _questions.length; i++) {
        if (!isQuestionAnswered(i)) {
          nextUnansweredIndex = i;
          break;
        }
      }
    }

    // Go to next question
    if (nextUnansweredIndex == -1) {
      if (_currentQuestionIndex < _questions.length - 1) {
        nextUnansweredIndex = _currentQuestionIndex + 1;
      } else {
        return;
      }
    }

    _currentQuestionIndex = nextUnansweredIndex;
    _currentQuestionController.add(currentQuestion);
    _userAnswerController.add('');
    _asrService.resetTranscription();
    _isAsrActive = false;

    // NEW: Start timer for new question
    _startQuestionTimer();

    _clearOldCacheEntries();

    // FIXED: Ensure auto-record can be triggered
    if (_autoPlayEnabled && _apiHealthy) {
      // Small delay to ensure clean state transition
      await Future.delayed(const Duration(milliseconds: 300));
      if (!_isDisposed) {
        await _playCurrentQuestion(); // This will now properly trigger auto-record
      }
    }
  }

  bool isQuestionAnswered(int questionIndex) {
    if (_isDisposed || questionIndex < 0 || questionIndex >= _questions.length)
      return false;
    final questionId = _questions[questionIndex].id;
    return userAnswers.any((answer) => answer.questionId == questionId);
  }

  // CRITICAL FIX: Ensure ASR state is properly synchronized with error handling
  Future<void> startVoiceInput() async {
    if (!_canStartVoiceInput) {
      if (kDebugMode) {
        print(
          '🎙️ startVoiceInput blocked: disposed=$_isDisposed, apiHealthy=$_apiHealthy, processing=$_isProcessingAnswer, asrActive=$_isAsrActive',
        );
      }
      return;
    }

    try {
      _isAsrActive = true; // Set state immediately before service call
      await _asrService.startRecording(maxDurationSeconds: 5);
      if (kDebugMode) {
        print('🎙️ ASR recording started successfully');
      }
    } catch (e) {
      // CRITICAL: Always reset state on failure
      _isAsrActive = false;
      if (kDebugMode) {
        print('🚨 Error starting voice input: $e');
      }
      await _speakYorubaFeedback(
        'Aṣiṣe ni ṣiṣẹ igbanilaaye. Jọwọ tẹ bọtini lati gbiyanju lẹẹkansi.',
      );
      await retryApiConnection();
    }
  }

  // CRITICAL FIX: Ensure ASR is fully stopped and state is reset
  Future<void> stopVoiceInput() async {
    if (!_isDisposed) {
      _isAsrActive = false; // Mark as inactive first
      await _asrService.stopRecording();
      if (kDebugMode) {
        print('🎙️ ASR recording stopped');
      }
    }
  }

  Future<void> _checkApiHealth() async {
    _apiHealthy = await _ttsService.checkApiHealth();
    _apiHealthController.add(_apiHealthy);
    if (kDebugMode) {
      print(_apiHealthy ? '✅ API healthy' : '❌ API unavailable');
    }
  }

  Future<void> _preloadAllAudio() async {
    unawaited(_ttsService.preloadAllQuestions(_questions));
  }

  Future<void> stop() async {
    if (!_isDisposed) {
      _isAsrActive = false; // Reset state first
      // await _ttsService.stop();
      await _asrService.stopRecording();
    }
  }

  Future<void> nextQuestion() async {
    await stop();

    if (_currentQuestionIndex < _questions.length - 1) {
      _currentQuestionIndex++;
      _currentQuestionController.add(currentQuestion);
      _userAnswerController.add('');
      _asrService.resetTranscription();
      _isAsrActive = false;

      // NEW: Start timer
      _startQuestionTimer();

      if (_autoPlayEnabled && _apiHealthy) {
        await _playCurrentQuestion();
      }
    }
  }

  Future<void> previousQuestion() async {
    await stop();

    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      _currentQuestionController.add(currentQuestion);
      _userAnswerController.add('');
      _asrService.resetTranscription();
      _isAsrActive = false;

      // NEW: Start timer
      _startQuestionTimer();

      if (_autoPlayEnabled && _apiHealthy) {
        await _playCurrentQuestion();
      }
    }
  }

  // CRITICAL FIX: Ensure proper trigger for auto-record
  Future<void> _playCurrentQuestion() async {
    if (!_isDisposed && _apiHealthy) {
      await _speakWithCaching(
        currentQuestion.ttsText,
        'yoruba',
        triggerAutoRecord: true, // Enable auto-record trigger
      );
    }
  }

  Future<void> replayCurrentQuestion() async {
    await _playCurrentQuestion();
  }

  Future<void> handleButtonAnswer(String answer) async {
    if (_isDisposed || _isProcessingAnswer) return;

    _isProcessingAnswer = true;
    _isProcessingAnswerController.add(true);
    _userAnswerController.add(answer);

    _addUserAnswer(answer);

    await Future.delayed(const Duration(milliseconds: 1000));
    if (!_isDisposed) {
      await navigateToNextUnanswered();
    }

    _isProcessingAnswer = false;
    _isProcessingAnswerController.add(false);
  }

  Future<File?> exportToCSV(String diseaseName) async {
    if (_isDisposed || userAnswers.isEmpty) return null;

    return await _questionService.exportSurveyToCSV(
      diseaseId: _currentDiseaseId,
      diseaseName: diseaseName,
      answers: userAnswers,
    );
  }

  void clearAnswers() {
    if (!_isDisposed && _diseaseAnswers.containsKey(_currentDiseaseId)) {
      _diseaseAnswers[_currentDiseaseId]!.clear();
      _answersController.add(<YorubaAnswer>[]);

      // Reset timings
      _questionTimings.clear();
      _surveyStartTime = null;
      _surveyEndTime = null;
      _currentQuestionTiming = null;
      _emitTimingUpdates();
    }
  }

  void toggleAutoPlay() {
    if (!_isDisposed) {
      _autoPlayEnabled = !_autoPlayEnabled;
      _autoPlayController.add(_autoPlayEnabled);
    }
  }

  Future<void> retryApiConnection() async {
    if (_isDisposed) return;

    if (kDebugMode) {
      print('🔄 Retrying API...');
    }

    await _checkApiHealth();

    if (_apiHealthy) {
      _preloadAllAudio();
    }
  }

  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _isAsrActive = false;
    _isProcessingAnswer = false;

    // Stop timers
    _timingUpdateTimer?.cancel();

    _clearTextCache();

    await _ttsService.dispose();
    await _asrService.dispose();

    final controllers = [
      _currentQuestionController,
      _autoPlayController,
      _apiHealthController,
      _userAnswerController,
      _isProcessingAnswerController,
      _answersController,
      _handsFreeModeController,
      _currentQuestionTimeController,
      _totalSurveyTimeController,
    ];

    for (final controller in controllers) {
      if (!controller.isClosed) {
        controller.close();
      }
    }

    _diseaseAnswers.clear();
  }
}

extension UnawaiteExtension on Future<void> {
  void unawaited() {}
}
