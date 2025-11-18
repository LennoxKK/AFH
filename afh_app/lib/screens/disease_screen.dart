// lib/screens/diseases_screen.dart - UPDATED WITH FALLBACK SUPPORT

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final ScrollController _scrollController = ScrollController();
  List<DiseaseData> _diseases = [];
  bool _isLoading = true;
  String _errorMessage = '';
  bool _showHeader = true;
  double _lastScrollOffset = 0;
  bool _usingFallbackData = false; // NEW: Track if using fallback data

  // Green theme colors
  final Color _primaryGreen = Color(0xFF2E7D32);
  final Color _lightGreen = Color(0xFFE8F5E8);
  final Color _mediumGreen = Color(0xFF4CAF50);
  final Color _darkGreen = Color(0xFF1B5E20);
  final Color _accentGreen = Color(0xFF66BB6A);

  @override
  void initState() {
    super.initState();
    _loadDiseases();
    _setupScrollListener();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      final currentOffset = _scrollController.offset;
      
      if (currentOffset <= 0) {
        if (!_showHeader) {
          setState(() {
            _showHeader = true;
          });
        }
      } else if (currentOffset > _lastScrollOffset && currentOffset > 100) {
        if (_showHeader) {
          setState(() {
            _showHeader = false;
          });
        }
      } else if (currentOffset < _lastScrollOffset) {
        if (!_showHeader) {
          setState(() {
            _showHeader = true;
          });
        }
      }
      
      _lastScrollOffset = currentOffset;
    });
  }

  Future<void> _loadDiseases() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _usingFallbackData = false; // Reset fallback flag
    });

    try {
      final response = await _diseaseService.getAllDiseases();
      if (response != null && response.success) {
        final diseases = response.asDiseaseList;
        
        if (diseases != null && diseases.isNotEmpty) {
          setState(() {
            _diseases = diseases;
            _usingFallbackData = _diseaseService.isUsingFallbackData(response); // NEW: Check if using fallback
          });
        } else {
          setState(() {
            _errorMessage = 'No diseases data available';
          });
        }
      } else {
        setState(() {
          _errorMessage = response?.message ?? 'Failed to load diseases information';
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

  void _navigateToLanguageSelection(DiseaseData disease) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => LanguageSelectionScreen(
          diseaseName: disease.diseaseName,
          diseaseId: disease.diseaseId,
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
            color: Colors.white,
          ),
        ),
        backgroundColor: _primaryGreen,
        elevation: 2,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: _primaryGreen,
        ),
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
      backgroundColor: _lightGreen,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_errorMessage.isNotEmpty) {
      return _buildErrorState();
    }

    if (_diseases.isEmpty) {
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
            valueColor: AlwaysStoppedAnimation<Color>(_primaryGreen),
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
    return Padding(
      padding: EdgeInsets.all(24),
      child: Center(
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
              onPressed: _loadDiseases,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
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
    return Column(
      children: [
        // NEW: Show fallback indicator if using dummy data
        if (_usingFallbackData) _buildFallbackIndicator(),
        if (_showHeader) _buildHeaderSection(),
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_showHeader) SizedBox(height: 16),
                _buildDiseasesGrid(),
                SizedBox(height: 24),
                _buildAdditionalInfo(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // NEW: Fallback data indicator
  Widget _buildFallbackIndicator() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.orange.shade50,
      child: Row(
        children: [
          Icon(Icons.wifi_off, size: 16, color: Colors.orange.shade700),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Using offline data - Some features may be limited',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange.shade800,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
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
                  color: _lightGreen,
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
                  color: _primaryGreen,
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
                        color: _darkGreen,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Learn about diseases and participate in surveys',
                      style: TextStyle(
                        fontSize: 14,
                        color: _mediumGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          Text(
            'Available Surveys (${_diseases.length})',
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

  Widget _buildDiseasesGrid() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: _diseases.map((disease) => 
          Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: DiseaseCard(
              disease: disease,
              onTakeSurvey: () => _navigateToLanguageSelection(disease),
              primaryColor: _primaryGreen,
              accentColor: _accentGreen,
            ),
          ),
        ).toList(),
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
                      color: _lightGreen,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.new_releases,
                      color: _primaryGreen,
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
              color: _lightGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 16,
              color: _primaryGreen,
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