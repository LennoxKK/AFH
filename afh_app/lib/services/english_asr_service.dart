// lib/services/english_asr_service.dart

import 'dart:async';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter/foundation.dart';

// MODIFIED: Removed singleton pattern - now a regular instantiable class
class EnglishASRService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  // MODIFIED: Make controllers instance variables (not static)
  final StreamController<bool> _isRecordingController;
  final StreamController<String> _transcriptionController;
  final StreamController<bool> _isLoadingController;

  bool _isRecording = false;
  bool _isInitialized = false;

  // MODIFIED: Constructor now creates fresh controllers
  EnglishASRService()
      : _isRecordingController = StreamController<bool>.broadcast(),
        _transcriptionController = StreamController<String>.broadcast(),
        _isLoadingController = StreamController<bool>.broadcast();

  Stream<bool> get isRecordingStream => _isRecordingController.stream;
  Stream<String> get transcriptionStream => _transcriptionController.stream;
  Stream<bool> get isLoadingStream => _isLoadingController.stream;

  bool get isRecording => _isRecording;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    if (!_isLoadingController.isClosed) {
      _isLoadingController.add(true);
    }
    
    try {
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          if (kDebugMode) {
            print('Speech status: $status');
          }
          if (status == 'done' && _isRecording) {
            _stopListening();
          }
        },
        onError: (error) {
          if (kDebugMode) {
            print('Speech error: $error');
          }
          _stopListening();
        },
      );
      
      return _isInitialized;
    } finally {
      if (!_isLoadingController.isClosed) {
        _isLoadingController.add(false);
      }
    }
  }

  Future<void> startListening({int maxDurationSeconds = 5}) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (!_isInitialized) {
      throw Exception('Speech recognition not available');
    }

    if (_isRecording) {
      await stopListening();
    }

    _isRecording = true;
    if (!_isRecordingController.isClosed) {
      _isRecordingController.add(true);
    }

    try {
      await _speech.listen(
        onResult: (result) {
          if (result.finalResult && !_transcriptionController.isClosed) {
            final transcription = result.recognizedWords;
            if (transcription.isNotEmpty) {
              _transcriptionController.add(transcription);
              if (kDebugMode) {
                print('🎯 English Transcription: $transcription');
              }
            }
          }
        },
        listenFor: Duration(seconds: maxDurationSeconds),
        pauseFor: Duration(seconds: 3),
        partialResults: true,
        localeId: 'en_US',
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error starting English speech recognition: $e');
      }
      _stopListening();
      rethrow;
    }
  }

  Future<void> stopListening() async {
    if (!_isRecording) return;

    try {
      await _speech.stop();
    } catch (e) {
      if (kDebugMode) {
        print('Error stopping English speech recognition: $e');
      }
    } finally {
      _stopListening();
    }
  }

  void _stopListening() {
    _isRecording = false;
    if (!_isRecordingController.isClosed) {
      _isRecordingController.add(false);
    }
  }

  void resetTranscription() {
    if (!_transcriptionController.isClosed) {
      _transcriptionController.add('');
    }
  }

  // MODIFIED: Dispose with safety checks
  Future<void> dispose() async {
    await stopListening();
    
    // ADD: Close controllers only if not already closed
    if (!_isRecordingController.isClosed) {
      _isRecordingController.close();
    }
    if (!_transcriptionController.isClosed) {
      _transcriptionController.close();
    }
    if (!_isLoadingController.isClosed) {
      _isLoadingController.close();
    }
  }
}