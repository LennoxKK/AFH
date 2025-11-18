// lib/services/english_tts_service.dart

import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/foundation.dart';

// MODIFIED: Removed singleton pattern - now a regular instantiable class
class EnglishTTSService {
  final FlutterTts _flutterTts = FlutterTts();
  
  // MODIFIED: Make controllers instance variables (not static)
  final StreamController<bool> _isPlayingController;
  final StreamController<bool> _isLoadingController;
  
  bool _isPlaying = false;
  bool _isLoading = false;
  
  // MODIFIED: Constructor now creates fresh controllers
  EnglishTTSService() 
      : _isPlayingController = StreamController<bool>.broadcast(),
        _isLoadingController = StreamController<bool>.broadcast() {
    _initTts();
  }
  
  // MODIFIED: Extracted initialization to separate method
  void _initTts() {
    // Configure TTS for English
    _flutterTts.setLanguage("en-US");
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setVolume(1.0);
    _flutterTts.setPitch(1.0);
    
    // Setup completion handler
    _flutterTts.setCompletionHandler(() {
      if (_isPlayingController.isClosed) return; // ADD: Safety check
      _isPlaying = false;
      _isPlayingController.add(false);
    });
    
    // Setup error handler
    _flutterTts.setErrorHandler((msg) {
      if (_isPlayingController.isClosed || _isLoadingController.isClosed) return; // ADD: Safety check
      if (kDebugMode) {
        print('TTS Error: $msg');
      }
      _isPlaying = false;
      _isLoading = false;
      _isPlayingController.add(false);
      _isLoadingController.add(false);
    });
    
    // Setup start handler
    _flutterTts.setStartHandler(() {
      if (_isLoadingController.isClosed || _isPlayingController.isClosed) return; // ADD: Safety check
      _isLoading = false;
      _isPlaying = true;
      _isLoadingController.add(false);
      _isPlayingController.add(true);
    });
  }
  
  Stream<bool> get isPlayingStream => _isPlayingController.stream;
  Stream<bool> get isLoadingStream => _isLoadingController.stream;
  
  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;

  Future<void> speak(String text) async {
    if (text.isEmpty) return;
    
    if (_isPlaying) {
      await stop();
    }
    
    _isLoading = true;
    if (!_isLoadingController.isClosed) {
      _isLoadingController.add(true);
    }
    
    try {
      await _flutterTts.speak(text);
    } catch (e) {
      if (kDebugMode) {
        print('English TTS Error: $e');
      }
      _isLoading = false;
      if (!_isLoadingController.isClosed) {
        _isLoadingController.add(false);
      }
    }
  }

  Future<void> stop() async {
    try {
      await _flutterTts.stop();
      _isPlaying = false;
      _isLoading = false;
      if (!_isPlayingController.isClosed) {
        _isPlayingController.add(false);
      }
      if (!_isLoadingController.isClosed) {
        _isLoadingController.add(false);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping English TTS: $e');
      }
    }
  }

  // MODIFIED: Dispose with safety checks
  Future<void> dispose() async {
    await stop();
    
    // ADD: Close controllers only if not already closed
    if (!_isPlayingController.isClosed) {
      _isPlayingController.close();
    }
    if (!_isLoadingController.isClosed) {
      _isLoadingController.close();
    }
  }
}