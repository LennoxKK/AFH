// lib/managers/question_manager.dart

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/yoruba_questions.dart';
import '../services/tts_service.dart';
import '../services/asr_service.dart';
import '../utils/text_normalizer.dart';
import '../utils/string_matcher.dart'; // Import the StringMatcher

class QuestionManager {
  final TTSService _ttsService = TTSService();
  final ASRService _asrService = ASRService();
  final List<YorubaQuestion> _questions;
  int _currentQuestionIndex = 0;
  final StreamController<YorubaQuestion> _currentQuestionController = StreamController<YorubaQuestion>.broadcast();
  final StreamController<bool> _autoPlayController = StreamController<bool>.broadcast();
  final StreamController<bool> _apiHealthController = StreamController<bool>.broadcast();
  final StreamController<String> _userAnswerController = StreamController<String>.broadcast();
  final StreamController<bool> _isProcessingAnswerController = StreamController<bool>.broadcast();
  
  bool _autoPlayEnabled = true;
  bool _apiHealthy = false;
  bool _isProcessingAnswer = false;
  
  QuestionManager(this._questions);
  
  Stream<YorubaQuestion> get currentQuestionStream => _currentQuestionController.stream;
  Stream<bool> get autoPlayStream => _autoPlayController.stream;
  Stream<bool> get isPlayingStream => _ttsService.isPlayingStream;
  Stream<bool> get isLoadingStream => _ttsService.isLoadingStream;
  Stream<bool> get apiHealthStream => _apiHealthController.stream;
  Stream<String> get userAnswerStream => _userAnswerController.stream;
  Stream<bool> get isProcessingAnswerStream => _isProcessingAnswerController.stream;
  Stream<bool> get isRecordingStream => _asrService.isRecordingStream;
  Stream<String> get transcriptionStream => _asrService.transcriptionStream;
  Stream<bool> get asrLoadingStream => _asrService.isLoadingStream;
  
  YorubaQuestion get currentQuestion => _questions[_currentQuestionIndex];
  bool get isApiHealthy => _apiHealthy;
  bool get isProcessingAnswer => _isProcessingAnswer;
  
  Future<void> initialize() async {
    await _ttsService.init();
    
    // Check API health first
    await _checkApiHealth();
    
    // Start background caching if API is healthy
    if (_apiHealthy) {
      _preloadAllAudio();
    } else {
      if (kDebugMode) {
        print('⚠️ API is unavailable - skipping audio preloading');
      }
    }
    
    // Setup ASR transcription listener
    _asrService.transcriptionStream.listen(_handleTranscription);
    
    // Start with first question
    _currentQuestionController.add(currentQuestion);
    
    if (_autoPlayEnabled && _apiHealthy) {
      _playCurrentQuestion();
    }
  }
  
  void _handleTranscription(String transcription) {
    if (transcription.isNotEmpty) {
      _processVoiceAnswer(transcription);
    } else {
      // Handle empty transcription
      if (kDebugMode) {
        print('🔇 No speech detected');
      }
      _showEmptyVoiceFeedback();
    }
  }
  
  void _showEmptyVoiceFeedback() {
    _userAnswerController.add('No speech detected. Please try again.');
    Future.delayed(Duration(seconds: 2), () {
      _userAnswerController.add('');
    });
  }
  
  Future<void> _processVoiceAnswer(String transcription) async {
    if (_isProcessingAnswer) return;
    
    _isProcessingAnswer = true;
    _isProcessingAnswerController.add(true);
    _userAnswerController.add(transcription);
    
    if (kDebugMode) {
      print('🎯 Processing voice answer: $transcription');
    }
    
    try {
      // Clean the transcription first
      final cleanedTranscription = _cleanTranscription(transcription);
      
      if (cleanedTranscription.isEmpty) {
        _showEmptyVoiceFeedback();
        return;
      }
      
      // Find the best matching option
      final matchedOption = _findBestMatch(cleanedTranscription, currentQuestion.options);
      
      if (matchedOption != null) {
        if (kDebugMode) {
          print('✅ Matched option: $matchedOption');
        }
        
        // Show success feedback
        _userAnswerController.add('Selected: $matchedOption');
        
        // Auto-proceed to next question after a short delay
        await Future.delayed(const Duration(milliseconds: 1500));
        await nextQuestion();
      } else {
        if (kDebugMode) {
          print('❌ No matching option found for: $transcription');
        }
        // Show no match feedback
        _userAnswerController.add('No match found. Please try again.');
        Future.delayed(Duration(seconds: 2), () {
          _userAnswerController.add('');
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error processing voice answer: $e');
      }
      // Show error feedback
      _userAnswerController.add('Error processing voice. Please try again.');
      Future.delayed(Duration(seconds: 2), () {
        _userAnswerController.add('');
      });
    } finally {
      _isProcessingAnswer = false;
      _isProcessingAnswerController.add(false);
    }
  }
  
  // Add the missing _findBestMatch method
  String? _findBestMatch(String transcription, List<String> options) {
    if (kDebugMode) {
      print('🔄 Original transcription: "$transcription"');
      final normalized = TextNormalizer.normalizeForComparison(transcription);
      print('🔄 Normalized transcription: "$normalized"');
    }
    
    // Use the safe wrapper
    final matchedOption = StringMatcher.findBestMatchSafe(
      transcription, 
      options,
      threshold: 0.8, // High threshold for strict matching
    );
    
    if (kDebugMode) {
      if (matchedOption != null) {
        print('✅ Matched option: $matchedOption');
      } else {
        print('❌ No match found');
        
        // Show close matches for debugging
        final allMatches = StringMatcher.getAllMatches(transcription, options, threshold: 0.3);
        if (allMatches.isNotEmpty) {
          print('🔍 Close matches:');
          for (final match in allMatches) {
            print('  ${match['target']}: ${(match['rating'] as double).toStringAsFixed(3)}');
          }
        }
      }
    }
    
    return matchedOption;
  }
  
  String _cleanTranscription(String transcription) {
    // Use text normalizer instead of manual cleaning
    String cleaned = TextNormalizer.normalizeForComparison(transcription);
    
    // Remove common filler words (optional)
    final fillerWords = ['um', 'uh', 'ah', 'like', 'you know', 'well'];
    for (final filler in fillerWords) {
      final normalizedFiller = TextNormalizer.normalizeForComparison(filler);
      cleaned = cleaned.replaceAll(normalizedFiller, '');
    }
    
    // Remove extra spaces again
    cleaned = cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    return cleaned;
  }
  
  Future<void> startVoiceInput() async {
    if (!_apiHealthy || _isProcessingAnswer) return;
    
    try {
      await _asrService.startRecording(maxDurationSeconds: 5); // 5-second limit
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Error starting voice input: $e');
      }
    }
  }
  
  Future<void> stopVoiceInput() async {
    await _asrService.stopRecording();
  }
  
  Future<void> _checkApiHealth() async {
    _apiHealthy = await _ttsService.checkApiHealth();
    _apiHealthController.add(_apiHealthy);
    if (kDebugMode) {
      print(_apiHealthy ? '✅ API is healthy' : '❌ API is unavailable');
    }
  }
  
  Future<void> _preloadAllAudio() async {
    unawaited(_ttsService.preloadAllQuestions(_questions));
  }
  
  // Add stop method
  Future<void> stop() async {
    await _ttsService.stop();
    await _asrService.stopRecording();
  }
  
  Future<void> nextQuestion() async {
    await stop();
    
    if (_currentQuestionIndex < _questions.length - 1) {
      _currentQuestionIndex++;
      _currentQuestionController.add(currentQuestion);
      _userAnswerController.add(''); // Clear previous answer
      _asrService.resetTranscription();
      
      if (_autoPlayEnabled && _apiHealthy) {
        await _playCurrentQuestion();
      }
    } else {
      // End of questions
      if (kDebugMode) {
        print('🏁 All questions completed');
      }
    }
  }
  
  Future<void> previousQuestion() async {
    await stop();
    
    if (_currentQuestionIndex > 0) {
      _currentQuestionIndex--;
      _currentQuestionController.add(currentQuestion);
      _userAnswerController.add(''); // Clear previous answer
      _asrService.resetTranscription();
      
      if (_autoPlayEnabled && _apiHealthy) {
        await _playCurrentQuestion();
      }
    }
  }
  
  Future<void> _playCurrentQuestion() async {
    if (_apiHealthy) {
      await _ttsService.speak(currentQuestion.ttsText, 'yoruba');
    } else {
      if (kDebugMode) {
        print('⚠️ Cannot play audio - API is unavailable');
      }
    }
  }
  
  Future<void> replayCurrentQuestion() async {
    await _playCurrentQuestion();
  }
  
  // Handle button answer (manual selection)
  Future<void> handleButtonAnswer(String answer) async {
    if (_isProcessingAnswer) return;
    
    _isProcessingAnswer = true;
    _isProcessingAnswerController.add(true);
    _userAnswerController.add(answer);
    
    if (kDebugMode) {
      print('✅ Button answer selected: $answer');
    }
    
    // Auto-proceed to next question after a short delay
    await Future.delayed(const Duration(milliseconds: 1000));
    await nextQuestion();
    
    _isProcessingAnswer = false;
    _isProcessingAnswerController.add(false);
  }
  
  Future<void> retryApiConnection() async {
    await _checkApiHealth();
    if (_apiHealthy) {
      _preloadAllAudio();
    }
  }
  
  void toggleAutoPlay() {
    _autoPlayEnabled = !_autoPlayEnabled;
    _autoPlayController.add(_autoPlayEnabled);
  }
  
  Future<void> dispose() async {
    await _ttsService.dispose();
    await _asrService.dispose();
    _currentQuestionController.close();
    _autoPlayController.close();
    _apiHealthController.close();
    _userAnswerController.close();
    _isProcessingAnswerController.close();
  }
}