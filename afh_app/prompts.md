
Here is a disease screen and I want:
1. To add the diseaseses so that we can have three diseases displayed and not one.
2. To make every component to be within the safe area of the screen, nothing past the bottom navigation and past the top status bar or overlapping.
3. I want to make it more professional and mordern and appealing to any user, ensure there is a common theme, green and it's shades

Below is how the endpoint json likes for the two diseases:

{
  "status": "success",
  "data": [
    {
      "disease_id": 1,
      "disease_name": "Malaria",
      "description": "Malaria is a serious disease caused by a parasite that is spread to humans through the bites of infected mosquitoes. Common symptoms include fever, chills, and flu-like illness. If left untreated, malaria can become life-threatening. It is most prevalent in tropical and subtropical regions.",
      "image_path": "images/diseases/malaria.jpeg",
      "is_active": true,
      "created_at": null,
      "updated_at": "2025-06-16T08:01:38.000000Z"
    },
    {
      "disease_id": 2,
      "disease_name": "Heat Stress",
      "description": "Heat stress is a dangerous condition caused by your body overheating in hot environments. It can lead to symptoms like dizziness, cramps, and even life-threatening heat stroke. Staying cool and hydrated is crucial to avoid heat stress.",
      "image_path": "images/diseases/heat.jpeg",
      "is_active": true,
      "created_at": null,
      "updated_at": "2025-06-16T08:01:49.000000Z"
    },
    {
      "disease_id": 3,
      "disease_name": "Cholera",
      "description": "Cholera is a serious bacterial infection of the intestines that causes severe diarrhea and dehydration. It's typically spread through contaminated water or food. If left untreated, cholera can be fatal, but thankfully, it's easily treatable with rehydration and antibiotics.",
      "image_path": "images/diseases/cholera.jpeg",
      "is_active": true,
      "created_at": null,
      "updated_at": "2025-06-16T08:01:58.000000Z"
    }
  ]
}

Here is the code to be start with :
// lib/screens/diseases_screen.dart

import 'package:flutter/material.dart';
import '../services/disease_service.dart';
import '../models/disease_model.dart';
import '../widgets/disease_card.dart';
import '../config/api_config.dart';
import 'yoruba_questions_loading_screen.dart';
import 'language_selection_screen.dart';

class DiseasesScreen extends StatefulWidget {
  const DiseasesScreen({Key? key}) : super(key: key);

  @override
  State<DiseasesScreen> createState() => _DiseasesScreenState();
}

class _DiseasesScreenState extends State<DiseasesScreen> {
  final DiseaseService _diseaseService = DiseaseService();
  DiseaseData? _disease;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadDisease();
  }

  Future<void> _loadDisease() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await _diseaseService.getDisease(API.MALARIA_DISEASE_ID);
      if (response != null && response.success) {
        setState(() {
          _disease = response.data;
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load disease information';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToLanguageSelection() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => LanguageSelectionScreen(
          diseaseName: _disease?.diseaseName ?? 'Health',
          diseaseId: _disease?.diseaseId ?? 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Health Surveys',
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
      body: _buildBody(),
      backgroundColor: Colors.grey.shade50,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_errorMessage.isNotEmpty) {
      return _buildErrorState();
    }

    if (_disease == null) {
      return _buildEmptyState();
    }

    return _buildContent();
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
          ),
          SizedBox(height: 20),
          Text(
            'Loading Health Information...',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Please wait while we fetch the latest data',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.grey.shade400,
            ),
            SizedBox(height: 20),
            Text(
              'Unable to Load Data',
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 12),
            Text(
              _errorMessage,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _loadDisease,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Try Again',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.medical_services_outlined,
            size: 80,
            color: Colors.grey.shade400,
          ),
          SizedBox(height: 16),
          Text(
            'No Health Surveys Available',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderSection(),
          SizedBox(height: 8),
          DiseaseCard(
            disease: _disease!,
            onTakeSurvey: _navigateToLanguageSelection,
          ),
          SizedBox(height: 24),
          _buildAdditionalInfo(),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.health_and_safety,
                  color: Colors.blue.shade600,
                  size: 28,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Health Awareness',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade800,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Learn about diseases and participate in surveys',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.blue.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          Text(
            'Available Surveys',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Select a disease to learn more and contribute to health research',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionalInfo() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.new_releases,
                      color: Colors.orange.shade600,
                      size: 20,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'More Surveys Coming Soon',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'We are continuously adding new health surveys to help communities',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Survey Features',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 12),
                  _buildFeatureItem(Icons.record_voice_over, 'Voice Input', 'Answer questions using your voice'),
                  _buildFeatureItem(Icons.volume_up, 'Text-to-Speech', 'Listen to questions in Yoruba'),
                  _buildFeatureItem(Icons.translate, 'Multiple Languages', 'Support for Yoruba and English'),
                  _buildFeatureItem(Icons.medical_information, 'Health Insights', 'Learn about disease prevention'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 16,
              color: Colors.blue.shade600,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade800,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


1. I want the disease card to always show the take survey button instead of just showing it when the user clicks the drop down, since it the core functionality it should be always visible.
2. the topmost card with the content Health awareness just before the top status bar should disappear when the diseases are scrolled upwards
