// lib/screens/language_selection_screen.dart - FIXED

import 'package:flutter/material.dart';
import 'yoruba_questions_loading_screen.dart';
import 'english_survey_screen.dart';

class LanguageSelectionScreen extends StatelessWidget {
  final String diseaseName;
  final int diseaseId;

  const LanguageSelectionScreen({
    Key? key,
    required this.diseaseName,
    required this.diseaseId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Choose Language',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.blue.shade50,
        foregroundColor: Colors.blue.shade800,
        elevation: 1,
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Select Survey Language',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Choose your preferred language for the $diseaseName survey',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 40),
            Expanded(
              child: Column(
                children: [
                  // ENGLISH CARD - navigates to English survey
                  _buildLanguageCard(
                    context,
                    language: 'English',
                    flag: '🇺🇸',
                    description: 'Take survey in English',
                    icon: Icons.language,
                    color: Colors.blue.shade600,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EnglishSurveyScreen(
                            initialDiseaseId: diseaseId,
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: 20),
                  // YORUBA CARD - navigates to Yoruba survey
                  _buildLanguageCard(
                    context,
                    language: 'Yoruba',
                    flag: '🇳🇬',
                    description: 'Ka iwádii náà ní èdè Yorùbá',
                    icon: Icons.record_voice_over,
                    color: Colors.green.shade600,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => YorubaQuestionScreen(
                            diseaseName: diseaseName,
                            diseaseId: diseaseId,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // FIXED: Removed duplicate onTap - now uses the parameter passed in
  Widget _buildLanguageCard(
    BuildContext context, {
    required String language,
    required String flag,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        // FIXED: Use the onTap parameter passed from build()
        // No hardcoded navigation logic here
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: color.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      flag,
                      style: TextStyle(fontSize: 20),
                    ),
                    Icon(
                      icon,
                      color: color,
                      size: 16,
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: Colors.grey.shade400,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}