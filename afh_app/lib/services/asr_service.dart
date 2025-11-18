// lib/services/asr_service.dart
// lib/services/asr_service.dart

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart'; // Add this import
import '../config/api_config.dart';

class ASRService {
  static final ASRService _instance = ASRService._internal();
  factory ASRService() => _instance;
  ASRService._internal();

  final AudioRecorder _audioRecorder = AudioRecorder();
  final StreamController<bool> _isRecordingController = StreamController<bool>.broadcast();
  final StreamController<String> _transcriptionController = StreamController<String>.broadcast();
  final StreamController<bool> _isLoadingController = StreamController<bool>.broadcast();

  // Global instance tracking
  static ASRService? _activeInstance;
  Timer? _recordingTimer;
  bool _isRecording = false;

  Stream<bool> get isRecordingStream => _isRecordingController.stream;
  Stream<String> get transcriptionStream => _transcriptionController.stream;
  Stream<bool> get isLoadingStream => _isLoadingController.stream;

  bool get isRecording => _isRecording;

  Future<void> startRecording({int maxDurationSeconds = 5}) async {
    // Stop any other active recording
    if (_activeInstance != null && _activeInstance != this) {
      if (kDebugMode) {
        print('🔫 Stopping ASR from another instance...');
      }
      await _activeInstance!.stopRecording();
      await Future.delayed(const Duration(milliseconds: 200));
    }

    _activeInstance = this;

    try {
      // Check and request permissions
      final permission = await _audioRecorder.hasPermission();
      if (!permission) {
        throw Exception('Microphone permission required');
      }

      // Start recording - FIXED: Added path parameter
      final tempDir = await getTemporaryDirectory();
      final filePath = '${tempDir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';
      
      await _audioRecorder.start(
        RecordConfig(encoder: AudioEncoder.aacLc),
        path: filePath, // Added required path parameter
      );

      _isRecording = true;
      _isRecordingController.add(true);

      // Auto-stop timer
      _recordingTimer = Timer(Duration(seconds: maxDurationSeconds), () {
        if (kDebugMode) {
          print('⏰ Max duration reached, auto-stopping');
        }
        stopRecording();
      });

      if (kDebugMode) {
        print('✅ Recording started at: $filePath');
      }
    } catch (e) {
      _isRecording = false;
      _isRecordingController.add(false);
      if (_activeInstance == this) _activeInstance = null;
      rethrow;
    }
  }

  Future<String?> stopRecording() async {
    if (!_isRecording) return null;

    _isRecording = false;
    _isRecordingController.add(false);
    _recordingTimer?.cancel();
    _recordingTimer = null;

    try {
      if (kDebugMode) {
        print('🛑 Stopping recording...');
      }

      final audioPath = await _audioRecorder.stop();
      if (audioPath == null) {
        throw Exception('No audio file generated');
      }

      if (kDebugMode) {
        print('🎵 Recording file ready: $audioPath');
      }

      return await _transcribeAudio(audioPath);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error stopping recording: $e');
      }
      rethrow;
    } finally {
      if (_activeInstance == this) _activeInstance = null;
    }
  }

  Future<String?> _transcribeAudio(String audioPath) async {
    _isLoadingController.add(true);

    try {
      final audioFile = File(audioPath);
      final audioBytes = await audioFile.readAsBytes();

      final request = http.MultipartRequest('POST', Uri.parse(API.TRANSCRIBE));
      request.headers['ngrok-skip-browser-warning'] = 'true';
      request.files.add(http.MultipartFile.fromBytes(
        'file',
        audioBytes,
        filename: 'recording.m4a',
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        // FIXED: Use json.decode instead of data.json
        final Map<String, dynamic> data = json.decode(response.body);
        final String transcription = data['transcription'] ?? '';
        
        _transcriptionController.add(transcription);
        
        if (kDebugMode) {
          print('📝 Transcription: $transcription');
        }
        
        return transcription;
      } else {
        throw Exception('ASR failed with status ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('🚨 Transcription error: $e');
      }
      _transcriptionController.add('');
      rethrow;
    } finally {
      _isLoadingController.add(false);
    }
  }

  void resetTranscription() {
    _transcriptionController.add('');
  }

  // Force stop all recordings globally
  static Future<void> forceStopAllRecordings() async {
    if (_activeInstance != null) {
      if (kDebugMode) {
        print('🛑 Force stopping all recordings...');
      }
      await _activeInstance!.stopRecording();
    }
  }

  Future<void> dispose() async {
    await stopRecording();
    await _audioRecorder.dispose();
    _isRecordingController.close();
    _transcriptionController.close();
    _isLoadingController.close();
  }
}