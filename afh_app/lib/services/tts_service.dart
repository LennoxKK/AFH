// lib/services/tts_service.dart

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../models/yoruba_questions.dart'; // Add this import
import '../config/api_config.dart';

class TTSService {
  static final TTSService _instance = TTSService._internal();
  factory TTSService() => _instance;
  TTSService._internal();
  
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Map<String, String> _cachedAudioPaths = {};
  final Set<String> _currentlyPreloading = {};
  final StreamController<bool> _isPlayingController = StreamController<bool>.broadcast();
  final StreamController<bool> _isLoadingController = StreamController<bool>.broadcast();
  
  // Track current playing instance
  static TTSService? _activeInstance;
  Completer<void>? _currentPlaybackCompleter;
  
  Stream<bool> get isPlayingStream => _isPlayingController.stream;
  Stream<bool> get isLoadingStream => _isLoadingController.stream;
  
  bool get isPlaying => _audioPlayer.playing;
  bool _loading = false;
  
  Future<void> init() async {
    // Setup audio player event listeners
    _audioPlayer.playbackEventStream.listen((event) {}, onError: (error) {
      _handlePlaybackError(error);
    });
    
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handlePlaybackComplete();
      }
    });
  }
  
  Future<void> stop() async {
    if (_activeInstance == this) {
      _activeInstance = null;
    }
    
    try {
      await _audioPlayer.stop();
      _isPlayingController.add(false);
      _currentPlaybackCompleter?.complete();
      _currentPlaybackCompleter = null;
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping audio: $e');
      }
    }
  }
  
  Future<void> speak(String text, String language) async {
    if (text.isEmpty || language == "english") return;
    
    // Stop any currently playing TTS from other instances
    if (_activeInstance != null && _activeInstance != this) {
      if (kDebugMode) {
        print('🔫 Stopping TTS from another instance...');
      }
      await _activeInstance!.stop();
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    _activeInstance = this;
    _isLoadingController.add(true);
    _loading = true;
    
    try {
      final audioPath = await _getAudioPathForText(text);
      
      // Stop current playback
      await _audioPlayer.stop();
      
      // Load and play the audio
      await _audioPlayer.setFilePath(audioPath);
      _isPlayingController.add(true);
      
      _currentPlaybackCompleter = Completer<void>();
      await _audioPlayer.play();
      await _currentPlaybackCompleter!.future;
      
    } catch (error) {
      if (kDebugMode) {
        print('TTS error: $error');
      }
      _handlePlaybackError(error);
    } finally {
      _isLoadingController.add(false);
      _loading = false;
      if (_activeInstance == this) {
        _activeInstance = null;
      }
    }
  }
  
  Future<void> preloadAllQuestions(List<YorubaQuestion> questions) async {
    // Filter only Yoruba questions
    final yorubaQuestions = questions.where((q) => q.ttsText.isNotEmpty).toList();
    
    for (final question in yorubaQuestions) {
      if (!_cachedAudioPaths.containsKey(question.ttsText) && 
          !_currentlyPreloading.contains(question.ttsText)) {
        _preloadSingleAudio(question.ttsText);
      }
    }
  }
  
  Future<void> _preloadSingleAudio(String text) async {
    _currentlyPreloading.add(text);
    
    try {
      final audioPath = await _getAudioPathForText(text, preloading: true);
      _cachedAudioPaths[text] = audioPath;
      if (kDebugMode) {
        print('✅ Preloaded audio for: ${text.substring(0, text.length > 30 ? 30 : text.length)}...');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to preload audio for: $text - Error: $e');
      }
    } finally {
      _currentlyPreloading.remove(text);
    }
  }
  
  Future<String> _getAudioPathForText(String text, {bool preloading = false}) async {
    // Check if already cached
    if (_cachedAudioPaths.containsKey(text)) {
      return _cachedAudioPaths[text]!;
    }
    
    // Generate cache key from text
    final cacheKey = _generateCacheKey(text);
    final directory = await getTemporaryDirectory();
    final filePath = '${directory.path}/tts_$cacheKey.wav';
    final file = File(filePath);
    
    // Check if file exists locally
    if (await file.exists()) {
      _cachedAudioPaths[text] = filePath;
      return filePath;
    }
    
    // Download from TTS API using the imported endpoint
    if (!preloading) {
      _isLoadingController.add(true);
    }
    
    try {
      final response = await http.post(
        Uri.parse(API.TTS),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'audio/wav',
          'ngrok-skip-browser-warning': 'true',
        },
        body: jsonEncode({'text': text}),
      );
      
      if (response.statusCode == 200) {
        await file.writeAsBytes(response.bodyBytes);
        _cachedAudioPaths[text] = filePath;
        if (kDebugMode) {
          print('🎯 Downloaded and cached TTS audio for: ${text.substring(0, text.length > 20 ? 20 : text.length)}...');
        }
        return filePath;
      } else {
        throw Exception('TTS API request failed with status ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 TTS API Error: $e');
      }
      rethrow;
    } finally {
      if (!preloading) {
        _isLoadingController.add(false);
      }
    }
  }
  
  String _generateCacheKey(String text) {
    return text.hashCode.toString();
  }
  
  void _handlePlaybackComplete() {
    _isPlayingController.add(false);
    _currentPlaybackCompleter?.complete();
    _currentPlaybackCompleter = null;
    
    if (_activeInstance == this) {
      _activeInstance = null;
    }
  }
  
  void _handlePlaybackError(dynamic error) {
    if (kDebugMode) {
      print('Playback error: $error');
    }
    _isPlayingController.add(false);
    _isLoadingController.add(false);
    _currentPlaybackCompleter?.completeError(error);
    _currentPlaybackCompleter = null;
    
    if (_activeInstance == this) {
      _activeInstance = null;
    }
  }
  
  // Health check for API
  Future<bool> checkApiHealth() async {
    try {
      final response = await http.get(
        Uri.parse(API.HEALTH),
        headers: {'ngrok-skip-browser-warning': 'true'},
      );
      return response.statusCode == 200;
    } catch (e) {
      if (kDebugMode) {
        print('Health check failed: $e');
      }
      return false;
    }
  }
  
  Future<void> dispose() async {
    await stop();
    await _audioPlayer.dispose();
    _isPlayingController.close();
    _isLoadingController.close();
  }
  
  // Force stop all TTS instances
  static Future<void> forceStopAllTTS() async {
    if (_activeInstance != null) {
      if (kDebugMode) {
        print('🛑 Force stopping all TTS...');
      }
      await _activeInstance!.stop();
    }
  }
}