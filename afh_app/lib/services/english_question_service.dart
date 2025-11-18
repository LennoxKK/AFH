// lib/services/english_question_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../config/api_config.dart';
import '../models/english_question.dart';
import '../models/survey_submission.dart';

class EnglishQuestionService {
  // EXISTING: Get disease questions
  Future<DiseaseQuestionsResponse?> getDiseaseQuestions(int diseaseId) async {
    try {
      final response = await http.get(
        Uri.parse(API.disease(diseaseId)),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        return DiseaseQuestionsResponse.fromJson(jsonResponse);
      } else {
        print('❌ English Questions API Error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      print('❌ English Questions Network Error: $e');
      return null;
    }
  }

  // NEW: Get current device location
  Future<LocationCoords?> getCurrentLocation() async {
    try {
      // Check location permission status
      LocationPermission permission = await Geolocator.checkPermission();
      
      if (permission == LocationPermission.denied) {
        // Request permission if not granted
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
          print('⚠️ Location permission permanently denied - open app settings');
        }
        return null;
      }
      
      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10), // Timeout after 10 seconds
      );
      
      if (kDebugMode) {
        print('📍 Location obtained: Lat=${position.latitude}, Long=${position.longitude}');
      }
      
      return LocationCoords(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting location: $e');
      }
      // Don't throw - location is optional, submission can continue without it
      return null;
    }
  }

  // NEW: Submit survey answers to backend
  Future<SurveySubmissionResponse?> submitSurveyAnswers({
    required int diseaseId,
    required List<Answer> answers,
    LocationCoords? location,
  }) async {
    try {
      if (answers.isEmpty) {
        throw Exception('No answers to submit');
      }

      // Build request body matching endpoint expectations
      final requestBody = {
        'disease_id': diseaseId,
        'answers': answers.map((answer) => answer.toJson()).toList(),
        if (location != null) 'location': location.toJson(),
      };

      if (kDebugMode) {
        print('📤 Submitting survey to ${API.submitSurvey}');
        print('📋 Request body: ${jsonEncode(requestBody)}');
      }

      final response = await http.post(
        Uri.parse(API.submitSurvey),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        Duration(seconds: 30), // 30 second timeout
        onTimeout: () {
          throw Exception('Submission request timed out');
        },
      );

      if (kDebugMode) {
        print('📥 Response status: ${response.statusCode}');
        print('📥 Response body: ${response.body}');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final jsonResponse = json.decode(response.body);
        final submissionResponse = SurveySubmissionResponse.fromJson(jsonResponse);
        
        if (submissionResponse.success) {
          if (kDebugMode) {
            print('✅ Survey submitted successfully for disease $diseaseId');
          }
          return submissionResponse;
        } else {
          throw Exception(
            submissionResponse.message ?? 'Submission failed on server'
          );
        }
      } else {
        throw Exception(
          'Submission failed: ${response.statusCode} - ${response.body}'
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error submitting survey: $e');
      }
      // Return error response that can be displayed to user
      return SurveySubmissionResponse(
        success: false,
        message: _extractUserFriendlyError(e.toString()),
      );
    }
  }

  // Helper: Extract user-friendly error messages
  String _extractUserFriendlyError(String error) {
    if (error.contains('timed out')) {
      return 'Network request timed out. Please check your connection and try again.';
    } else if (error.contains('No answers')) {
      return 'Please answer at least one question before submitting.';
    } else if (error.contains('Connection refused')) {
      return 'Cannot connect to server. Please check your internet connection.';
    } else if (error.contains('404')) {
      return 'Server endpoint not found. Please contact support.';
    } else if (error.contains('500')) {
      return 'Server error. Please try again later.';
    }
    return 'Failed to submit survey. Please try again.';
  }
}