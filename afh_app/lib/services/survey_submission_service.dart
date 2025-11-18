// services/survey_submission_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/survey_submission.dart';

class SurveySubmissionService {
  static Future<SurveySubmissionResponse> submitSurveyData({
    required int diseaseId,
    required LocationCoords? location,
    required List<Answer> answers,
  }) async {
    try {
      // Prepare payload
      final Map<String, dynamic> payload = {
        'disease_id': diseaseId,
        'location': location?.toJson(),
        'responses': answers.map((answer) => answer.toJson()).toList(),
      };

      print('🔵 Payload being sent: ${json.encode(payload)}');

      final response = await http.post(
        Uri.parse(API.submitSurvey),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: json.encode(payload),
      );

      print('🟡 Raw Server Response: ${response.body}');

      if (response.statusCode != 200) {
        throw Exception('Server returned ${response.statusCode}: ${response.body}');
      }

      // Handle potential non-JSON content in response
      final responseText = response.body;
      SurveySubmissionResponse parsedResponse;

      try {
        // Try direct JSON parsing first
        final Map<String, dynamic> jsonData = json.decode(responseText);
        parsedResponse = SurveySubmissionResponse.fromJson(jsonData);
      } catch (e) {
        // If direct parsing fails, try to extract JSON from string
        final jsonStartIndex = responseText.indexOf('{');
        final jsonEndIndex = responseText.lastIndexOf('}');

        if (jsonStartIndex == -1 || jsonEndIndex == -1) {
          throw Exception('No valid JSON found in the response.');
        }

        final jsonResponse = responseText.substring(jsonStartIndex, jsonEndIndex + 1);
        final Map<String, dynamic> jsonData = json.decode(jsonResponse);
        parsedResponse = SurveySubmissionResponse.fromJson(jsonData);
      }

      return parsedResponse;
    } catch (e) {
      print('🔴 Error in submitSurveyData: $e');
      throw Exception('Failed to submit survey data: $e');
    }
  }
}