// lib/services/yoruba_question_service.dart - CSV Export Service

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:geolocator/geolocator.dart';
import '../models/yoruba_questions.dart';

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

class YorubaQuestionService {
  // NEW: Get current device location
  Future<Map<String, double>?> getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        
        if (permission == LocationPermission.denied) {
          if (kDebugMode) {
            print('⚠️ Location permission denied by user');
          }
          return null;
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        if (kDebugMode) {
          print('⚠️ Location permission permanently denied');
        }
        return null;
      }
      
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      );
      
      if (kDebugMode) {
        print('📍 Location obtained: Lat=${position.latitude}, Long=${position.longitude}');
      }
      
      return {
        'latitude': position.latitude,
        'longitude': position.longitude,
      };
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting location: $e');
      }
      return null;
    }
  }

  // NEW: Export answers to CSV file
  Future<File?> exportSurveyToCSV({
    required int diseaseId,
    required String diseaseName,
    required List<YorubaAnswer> answers,
  }) async {
    try {
      if (answers.isEmpty) {
        throw Exception('No answers to export');
      }

      // Get location (optional)
      Map<String, double>? location = await getCurrentLocation();

      // Create CSV header
      final csvHeader = 'Disease ID,Disease Name,Question ID,Question Text,Answer Text,Timestamp,Latitude,Longitude\n';

      // Create CSV rows
      StringBuffer csvBuffer = StringBuffer(csvHeader);
      
      for (var answer in answers) {
        final escapedQuestion = _escapeCsvField(answer.questionText);
        final escapedAnswer = _escapeCsvField(answer.answerText);
        final latitude = location?['latitude']?.toStringAsFixed(6) ?? '';
        final longitude = location?['longitude']?.toStringAsFixed(6) ?? '';

        final row = '$diseaseId,"$diseaseName","${answer.questionId}","$escapedQuestion","$escapedAnswer","${answer.timestamp.toIso8601String()}","$latitude","$longitude"\n';
        csvBuffer.write(row);
      }

      // Get documents directory
      final directory = await getApplicationDocumentsDirectory();
      
      // Create filename with timestamp
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final filename = 'yoruba_survey_disease${diseaseId}_$timestamp.csv';
      final filePath = '${directory.path}/$filename';

      // Write to file
      final file = File(filePath);
      await file.writeAsString(csvBuffer.toString());

      if (kDebugMode) {
        print('✅ CSV exported successfully to: $filePath');
        print('📊 CSV Content:\n${csvBuffer.toString()}');
      }

      return file;

    } catch (e) {
      if (kDebugMode) {
        print('❌ Error exporting to CSV: $e');
      }
      return null;
    }
  }

  // Helper: Escape CSV special characters
  String _escapeCsvField(String field) {
    // Escape double quotes and wrap in quotes
    return field.replaceAll('"', '""');
  }

  // NEW: Get all exported CSVs
  Future<List<File>> getExportedCSVFiles() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final files = directory.listSync();
      
      return files
          .whereType<File>()
          .where((file) => file.path.endsWith('.csv'))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting CSV files: $e');
      }
      return [];
    }
  }

  // NEW: Delete a CSV file
  Future<bool> deleteCSVFile(File file) async {
    try {
      await file.delete();
      if (kDebugMode) {
        print('🗑️ CSV file deleted: ${file.path}');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error deleting CSV file: $e');
      }
      return false;
    }
  }

  // NEW: Get file size in readable format
  String getFileSizeString(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}