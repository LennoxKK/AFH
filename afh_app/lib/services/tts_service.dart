// lib/services/tts_service.dart

import 'dart:async';
import 'dart:io';
import 'dart:convert'; // FIXED: Changed from dart:json to dart:convert
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../models/yoruba_questions.dart';
import '../config/api_config.dart';

class TTSService {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Map<String, String> _cachedAudioPaths = {};
  final Set<String> _currentlyPreloading = {};
  final StreamController<bool> _isPlayingController =
      StreamController<bool>.broadcast();
  final StreamController<bool> _isLoadingController =
      StreamController<bool>.broadcast();

  Completer<void>? _currentPlaybackCompleter;
  bool _loading = false;
  bool _isDisposed = false;

  Stream<bool> get isPlayingStream => _isPlayingController.stream;
  Stream<bool> get isLoadingStream => _isLoadingController.stream;

  bool get isPlaying => _audioPlayer.playing;

  Future<void> init() async {
    if (_isDisposed) return;

    // Setup audio player event listeners
    _audioPlayer.playbackEventStream.listen(
      (event) {},
      onError: (error) {
        _handlePlaybackError(error);
      },
    );

    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        _handlePlaybackComplete();
      }
    });
  }

  Future<void> stop() async {
    if (_isDisposed) return;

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
    if (_isDisposed || text.isEmpty || language == "english") return;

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
      if (!_isDisposed) {
        _isLoadingController.add(false);
      }
      _loading = false;
    }
  }

  Future<void> preloadAllQuestions(List<YorubaQuestion> questions) async {
    if (_isDisposed) return;

    // Filter only Yoruba questions
    final yorubaQuestions = questions
        .where((q) => q.ttsText.isNotEmpty)
        .toList();

    for (final question in yorubaQuestions) {
      if (!_cachedAudioPaths.containsKey(question.ttsText) &&
          !_currentlyPreloading.contains(question.ttsText)) {
        _preloadSingleAudio(question.ttsText);
      }
    }
  }

  Future<void> _preloadSingleAudio(String text) async {
    if (_isDisposed) return;

    _currentlyPreloading.add(text);

    try {
      final audioPath = await _getAudioPathForText(text, preloading: true);
      _cachedAudioPaths[text] = audioPath;
      if (kDebugMode) {
        print(
          '✅ Preloaded audio for: ${text.substring(0, text.length > 30 ? 30 : text.length)}...',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to preload audio for: $text - Error: $e');
      }
    } finally {
      _currentlyPreloading.remove(text);
    }
  }

  Future<String> _getAudioPathForText(
    String text, {
    bool preloading = false,
  }) async {
    if (_isDisposed) throw Exception('TTS Service disposed');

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

    // Download from TTS API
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
          print(
            '🎯 Downloaded and cached TTS audio for: ${text.substring(0, text.length > 20 ? 20 : text.length)}...',
          );
        }
        return filePath;
      } else {
        throw Exception(
          'TTS API request failed with status ${response.statusCode}',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 TTS API Error: $e');
      }
      rethrow;
    } finally {
      if (!preloading && !_isDisposed) {
        _isLoadingController.add(false);
      }
    }
  }

  String _generateCacheKey(String text) {
    return text.hashCode.toString();
  }

  void _handlePlaybackComplete() {
    if (_isDisposed) return;
    _isPlayingController.add(false);
    _currentPlaybackCompleter?.complete();
    _currentPlaybackCompleter = null;
  }

  void _handlePlaybackError(dynamic error) {
    if (_isDisposed) return;
    if (kDebugMode) {
      print('Playback error: $error');
    }
    _isPlayingController.add(false);
    _isLoadingController.add(false);
    _currentPlaybackCompleter?.completeError(error);
    _currentPlaybackCompleter = null;
  }

  // Health check for API
  Future<bool> checkApiHealth() async {
    if (_isDisposed) return false;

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
    _isDisposed = true;
    await stop();
    await _audioPlayer.dispose();
    if (!_isPlayingController.isClosed) _isPlayingController.close();
    if (!_isLoadingController.isClosed) _isLoadingController.close();
  }
}
