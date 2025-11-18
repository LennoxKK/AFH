// lib/services/disease_service.dart - ENHANCED WITH FALLBACK DATA

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/disease_model.dart';
import '../config/api_config.dart';

class DiseaseService {
  Future<DiseaseResponse?> getDisease(int diseaseId) async {
    try {
      final response = await http.get(
        Uri.parse(API.disease(diseaseId)),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return DiseaseResponse.fromJson(data);
      } else {
        throw Exception('Failed to load disease: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching disease: $e');
      return null;
    }
  }

  Future<DiseaseResponse?> getAllDiseases() async {
    try {
      final response = await http.get(
        Uri.parse(API.diseases),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        
        // Enhanced validation based on API response structure
        if (data['status'] == 'success' || data['success'] == true) {
          return DiseaseResponse.fromJson(data);
        } else {
          throw Exception('API returned error: ${data['message']}');
        }
      } else {
        print('Failed to load diseases: ${response.statusCode} - ${response.body}');
        throw Exception('Server responded with status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error loading diseases from API: $e');
      print('🔄 Falling back to dummy data...');
      return _getFallbackDiseases();
    }
  }

  // NEW: Fallback dummy data that matches your API structure
  DiseaseResponse _getFallbackDiseases() {
    // Create dummy data that matches the exact structure your app expects
    final dummyData = [
      {
        'disease_id': API.MALARIA_DISEASE_ID,
        'disease_name': 'Malaria',
        'description': 'Malaria is a mosquito-borne infectious disease that affects humans and other animals. Symptoms include fever, tiredness, vomiting, and headaches.',
        'image_path': 'assets/images/malaria.jpg',
        'is_active': true,
        'created_at': '2024-01-01',
        'updated_at': '2024-01-01',
      },
      {
        'disease_id': API.CHOLERA_DISEASE_ID,
        'disease_name': 'Cholera',
        'description': 'Cholera is an infection of the small intestine by some strains of the bacterium Vibrio cholerae. Symptoms may range from none to mild to severe.',
        'image_path': 'assets/images/cholera.jpg',
        'is_active': true,
        'created_at': '2024-01-01',
        'updated_at': '2024-01-01',
      },
      {
        'disease_id': API.HEAT_STRESS_DISEASE_ID,
        'disease_name': 'Heat Stress',
        'description': 'Heat stress occurs when the body cannot get rid of excess heat. This happens when the body\'s temperature rises faster than it can cool itself down.',
        'image_path': 'assets/images/heat_stress.jpg',
        'is_active': true,
        'created_at': '2024-01-01',
        'updated_at': '2024-01-01',
      },
    ];

    // Return response in the same format as your API
    return DiseaseResponse(
      success: true,
      data: dummyData,
      status: 'success',
      message: 'Using fallback data - API unavailable',
    );
  }

  // NEW: Helper method to check if we're using fallback data
  bool isUsingFallbackData(DiseaseResponse response) {
    return response.message?.contains('fallback') ?? false;
  }
}