// lib/screens/diseases_screen.dart - FIXED OVERFLOW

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
  bool _usingFallbackData = false;

  // Modern green theme palette
  final Color _primaryGreen = Color(0xFF0A7B83);
  final Color _secondaryGreen = Color(0xFF34A8A4);
  final Color _accentGreen = Color(0xFF5CDB95);
  final Color _lightGreen = Color(0xFFF0F9F8);
  final Color _darkGreen = Color(0xFF065A60);
  final Color _surfaceWhite = Color(0xFFFFFFFF);
  final Color _textPrimary = Color(0xFF1A2B2A);
  final Color _textSecondary = Color(0xFF5D7270);
  final Color _errorColor = Color(0xFFE57373);
  final Color _warningColor = Color(0xFFFFB74D);

  // Design constants
  final double _cardBorderRadius = 16.0;
  final double _sectionSpacing = 16.0; // Reduced from 24
  final double _contentPadding = 16.0; // Reduced from 20
  final double _elementSpacing = 12.0; // Reduced from 16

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
      final shouldShowHeader =
          currentOffset <= 80 ||
          currentOffset < _lastScrollOffset; // Reduced threshold

      if (shouldShowHeader != _showHeader) {
        setState(() {
          _showHeader = shouldShowHeader;
        });
      }

      _lastScrollOffset = currentOffset;
    });
  }

  Future<void> _loadDiseases() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _usingFallbackData = false;
    });

    try {
      final response = await _diseaseService.getAllDiseases();
      if (response != null && response.success) {
        final diseases = response.asDiseaseList;

        if (diseases != null && diseases.isNotEmpty) {
          setState(() {
            _diseases = diseases;
            _usingFallbackData = _diseaseService.isUsingFallbackData(response);
          });
        } else {
          setState(() {
            _errorMessage = 'No health surveys available at the moment';
          });
        }
      } else {
        setState(() {
          _errorMessage =
              response?.message ?? 'Unable to load health information';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage =
            'Connection issue. Please check your internet and try again.';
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
      backgroundColor: _lightGreen,
      appBar: AppBar(
        title: Text(
          'Health Surveys',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            color: _surfaceWhite,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: _primaryGreen,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: _primaryGreen,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        shape: ContinuousRectangleBorder(
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(30),
            bottomRight: Radius.circular(30),
          ),
        ),
      ),
      body: SafeArea(bottom: false, child: _buildBody()),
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
          Container(
            width: 70, // Reduced size
            height: 70, // Reduced size
            decoration: BoxDecoration(
              color: _surfaceWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8, // Reduced blur
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              children: [
                Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(_primaryGreen),
                    strokeWidth: 3,
                  ),
                ),
                Center(
                  child: Icon(
                    Icons.medical_services,
                    color: _primaryGreen,
                    size: 28, // Reduced size
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: _elementSpacing),
          Text(
            'Loading Health Surveys',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 16, // Reduced font size
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4), // Reduced spacing
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Preparing the latest health information',
              style: TextStyle(
                color: _textSecondary,
                fontSize: 13, // Reduced font size
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Padding(
      padding: EdgeInsets.all(_contentPadding),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100, // Reduced size
              height: 100, // Reduced size
              decoration: BoxDecoration(
                color: _surfaceWhite,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8, // Reduced blur
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.error_outline_rounded,
                size: 40, // Reduced size
                color: _errorColor,
              ),
            ),
            SizedBox(height: _elementSpacing),
            Text(
              'Unable to Load',
              style: TextStyle(
                color: _textPrimary,
                fontSize: 18, // Reduced font size
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _errorMessage,
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 14, // Reduced font size
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: _elementSpacing),
            Container(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _loadDiseases,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: _surfaceWhite,
                  padding: EdgeInsets.symmetric(
                    vertical: 14,
                  ), // Reduced padding
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: Text(
                  'Try Again',
                  style: TextStyle(
                    fontSize: 15, // Reduced font size
                    fontWeight: FontWeight.w600,
                  ),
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
          Container(
            width: 100, // Reduced size
            height: 100, // Reduced size
            decoration: BoxDecoration(
              color: _surfaceWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8, // Reduced blur
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.medical_information,
              size: 40, // Reduced size
              color: _textSecondary,
            ),
          ),
          SizedBox(height: _elementSpacing),
          Text(
            'No Surveys Available',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 16, // Reduced font size
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 4), // Reduced spacing
          Text(
            'Check back later for new health surveys',
            style: TextStyle(
              color: _textSecondary,
              fontSize: 13, // Reduced font size
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Offline indicator
        if (_usingFallbackData) _buildFallbackIndicator(),

        // Animated header section
        AnimatedContainer(
          duration: Duration(milliseconds: 300),
          height: _showHeader ? null : 0,
          child: _showHeader ? _buildHeaderSection() : SizedBox.shrink(),
        ),

        // Main content - FIXED: Use Expanded with ListView instead of CustomScrollView
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: EdgeInsets.only(
              bottom: _contentPadding,
            ), // Bottom padding only
            children: [
              SizedBox(height: _sectionSpacing),

              // Diseases list
              ..._diseases
                  .map(
                    (disease) => Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: _contentPadding,
                        vertical: 6,
                      ), // Reduced vertical padding
                      child: DiseaseCard(
                        disease: disease,
                        onTakeSurvey: () =>
                            _navigateToLanguageSelection(disease),
                        primaryColor: _primaryGreen,
                        accentColor: _accentGreen,
                        cardBorderRadius: _cardBorderRadius,
                      ),
                    ),
                  )
                  .toList(),

              // Additional info section
              SizedBox(height: _sectionSpacing),
              _buildAdditionalInfo(),
              SizedBox(height: _contentPadding), // Extra bottom spacing
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackIndicator() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: _contentPadding,
        vertical: 10,
      ), // Reduced padding
      decoration: BoxDecoration(
        color: _warningColor.withOpacity(0.1),
        border: Border(
          bottom: BorderSide(color: _warningColor.withOpacity(0.2), width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 6, // Reduced size
            height: 6, // Reduced size
            decoration: BoxDecoration(
              color: _warningColor,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 10), // Reduced spacing
          Expanded(
            child: Text(
              'Using offline data - Some features may be limited',
              style: TextStyle(
                fontSize: 12, // Reduced font size
                color: _textPrimary,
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
      padding: EdgeInsets.all(_contentPadding),
      decoration: BoxDecoration(
        color: _surfaceWhite,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24), // Reduced radius
          bottomRight: Radius.circular(24), // Reduced radius
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06), // Reduced opacity
            blurRadius: 12, // Reduced blur
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main header content
          Row(
            children: [
              Container(
                width: 50, // Reduced size
                height: 50, // Reduced size
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_primaryGreen, _secondaryGreen],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _primaryGreen.withOpacity(0.2), // Reduced opacity
                      blurRadius: 8, // Reduced blur
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.health_and_safety_rounded,
                  color: _surfaceWhite,
                  size: 24, // Reduced size
                ),
              ),
              SizedBox(width: _elementSpacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Community Health',
                      style: TextStyle(
                        fontSize: 16, // Reduced font size
                        fontWeight: FontWeight.w700,
                        color: _textPrimary,
                        letterSpacing: -0.3, // Reduced letter spacing
                      ),
                    ),
                    SizedBox(height: 2), // Reduced spacing
                    Text(
                      'Participate in health awareness surveys',
                      style: TextStyle(
                        fontSize: 13, // Reduced font size
                        color: _textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: _elementSpacing),

          // Stats and info
          Container(
            padding: EdgeInsets.all(14), // Reduced padding
            decoration: BoxDecoration(
              color: _lightGreen,
              borderRadius: BorderRadius.circular(10), // Reduced radius
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatItem('${_diseases.length}', 'Surveys'),
                Container(
                  width: 1,
                  height: 24, // Reduced height
                  color: _primaryGreen.withOpacity(0.2),
                ),
                _buildStatItem('Voice', 'Enabled'),
                Container(
                  width: 1,
                  height: 24, // Reduced height
                  color: _primaryGreen.withOpacity(0.2),
                ),
                _buildStatItem('Yoruba', 'Support'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14, // Reduced font size
            fontWeight: FontWeight.w700,
            color: _primaryGreen,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11, // Reduced font size
            color: _textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildAdditionalInfo() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: _contentPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Features card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16), // Reduced padding
            decoration: BoxDecoration(
              color: _surfaceWhite,
              borderRadius: BorderRadius.circular(14), // Reduced radius
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04), // Reduced opacity
                  blurRadius: 8, // Reduced blur
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Survey Features',
                  style: TextStyle(
                    fontSize: 16, // Reduced font size
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
                SizedBox(height: 12), // Reduced spacing
                Column(
                  children: [
                    _buildModernFeatureItem(
                      Icons.mic_external_on_rounded,
                      'Voice Responses',
                      'Answer questions using voice input',
                    ),
                    _buildModernFeatureItem(
                      Icons.volume_up_rounded,
                      'Audio Questions',
                      'Listen to questions in clear audio',
                    ),
                    _buildModernFeatureItem(
                      Icons.translate_rounded,
                      'Bilingual Support',
                      'Available in Yoruba and English',
                    ),
                    _buildModernFeatureItem(
                      Icons.analytics_rounded,
                      'Health Insights',
                      'Learn about prevention and care',
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: _elementSpacing),

          // Coming soon card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16), // Reduced padding
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _primaryGreen.withOpacity(0.03),
                  _secondaryGreen.withOpacity(0.03),
                ], // Reduced opacity
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14), // Reduced radius
              border: Border.all(
                color: _primaryGreen.withOpacity(0.08), // Reduced opacity
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40, // Reduced size
                  height: 40, // Reduced size
                  decoration: BoxDecoration(
                    color: _primaryGreen.withOpacity(0.08), // Reduced opacity
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.new_releases_rounded,
                    color: _primaryGreen,
                    size: 18, // Reduced size
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'More Surveys Coming',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _textPrimary,
                          fontSize: 14, // Reduced font size
                        ),
                      ),
                      SizedBox(height: 2), // Reduced spacing
                      Text(
                        'We\'re continuously expanding our health survey collection',
                        style: TextStyle(
                          fontSize: 12, // Reduced font size
                          color: _textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModernFeatureItem(
    IconData icon,
    String title,
    String description,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10), // Reduced padding
      child: Row(
        children: [
          Container(
            width: 40, // Reduced size
            height: 40, // Reduced size
            decoration: BoxDecoration(
              color: _primaryGreen.withOpacity(0.08), // Reduced opacity
              borderRadius: BorderRadius.circular(10), // Reduced radius
            ),
            child: Icon(
              icon,
              size: 18, // Reduced size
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
                    fontWeight: FontWeight.w600,
                    color: _textPrimary,
                    fontSize: 14, // Reduced font size
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12, // Reduced font size
                    color: _textSecondary,
                    height: 1.3,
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
