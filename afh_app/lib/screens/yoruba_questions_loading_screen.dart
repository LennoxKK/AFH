// lib/screens/yoruba_questions_loading_screen.dart - MODERN UI + HANDS-FREE + TIMERS

import 'package:flutter/material.dart';
import '../models/yoruba_questions.dart';
import '../managers/questions_manager.dart';
import '../screens/yoruba_review_screen.dart';
import '../theme/app_theme.dart';

class YorubaQuestionScreen extends StatefulWidget {
  final String diseaseName;
  final int diseaseId;

  const YorubaQuestionScreen({
    Key? key,
    required this.diseaseName,
    required this.diseaseId,
  }) : super(key: key);

  @override
  State<YorubaQuestionScreen> createState() => _YorubaQuestionScreenState();
}

class _YorubaQuestionScreenState extends State<YorubaQuestionScreen>
    with SingleTickerProviderStateMixin {
  QuestionManager? _questionManager;
  bool _isInitializing = true;
  String? _errorMessage;
  late TabController _tabController;
  int _currentDiseaseId = -1;

  final List<Map<String, dynamic>> _diseases = [
    {'id': 1, 'name': 'Malaria'},
    {'id': 3, 'name': 'Cholera'},
    {'id': 2, 'name': 'Heatstress'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _diseases.length, vsync: this);
    final initialIndex = _getInitialTabIndex(widget.diseaseId);
    _tabController.index = initialIndex;

    _currentDiseaseId = _diseases[initialIndex]['id'] as int;
    _initializeSurvey(_currentDiseaseId);

    _tabController.addListener(_handleTabChange);
  }

  int _getInitialTabIndex(int diseaseId) {
    for (int i = 0; i < _diseases.length; i++) {
      if (_diseases[i]['id'] == diseaseId) return i;
    }
    return 0;
  }

  Future<void> _reinitializeManager() async {
    if (_isInitializing) return;
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      if (_questionManager != null && !_questionManager!.isDisposed) {
        await _questionManager!.dispose();
      }
      _questionManager = null;
      await _loadQuestionsForDisease(_currentDiseaseId);
    } catch (e) {
      if (mounted)
        setState(() {
          _errorMessage = _extractUserFriendlyError(e);
        });
    } finally {
      if (mounted) setState(() => _isInitializing = false);
    }
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) return;
    if (_questionManager?.isDisposed ?? false) {
      _reinitializeManager();
      return;
    }

    final selectedDisease = _diseases[_tabController.index];
    _currentDiseaseId = selectedDisease['id'] as int;
    _loadSurveyForDisease(_currentDiseaseId);
  }

  Future<void> _initializeSurvey(int diseaseId) async {
    try {
      setState(() => _isInitializing = true);
      await _loadQuestionsForDisease(diseaseId);
      if (mounted) setState(() => _isInitializing = false);
    } catch (e) {
      if (mounted)
        setState(() {
          _isInitializing = false;
          _errorMessage = _extractUserFriendlyError(e);
        });
    }
  }

  Future<void> _loadQuestionsForDisease(int diseaseId) async {
    final diseaseQuestions = getYorubaQuestionsByDisease(diseaseId);

    if (diseaseQuestions.isEmpty) {
      throw Exception('Kò sí àwọn ìbéèrè fún àìsàn ID: $diseaseId');
    }

    if (_questionManager != null && !_questionManager!.isDisposed) {
      await _questionManager!.dispose();
    }

    _questionManager = QuestionManager(diseaseQuestions);
    await _questionManager!.initialize(diseaseId: diseaseId);
  }

  Future<void> _loadSurveyForDisease(int diseaseId) async {
    try {
      if (!mounted) return;
      setState(() {
        _isInitializing = true;
        _errorMessage = null;
      });

      await _loadQuestionsForDisease(diseaseId);

      if (mounted) setState(() => _isInitializing = false);
    } catch (e) {
      if (mounted)
        setState(() {
          _isInitializing = false;
          _errorMessage = _extractUserFriendlyError(e);
        });
    }
  }

  Future<void> _navigateToReviewScreen() async {
    if (_questionManager == null ||
        !_questionManager!.areAllQuestionsAnswered) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Jọ̀wọ́ fẹ́ran gbogbo àwọn ìbéèrè kí o tó fi sílẹ̀.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => YorubaReviewScreen(
          answers: _questionManager!.userAnswers,
          diseaseId: _currentDiseaseId,
          diseaseName: _getDiseaseName(_currentDiseaseId),
          questions: _questionManager!.questions,
          onSubmissionComplete: _handleSubmissionComplete,
          // NEW: Pass timing data
          totalSurveyDuration: _questionManager!.totalSurveyDuration,
        ),
      ),
    );
  }

  void _handleSubmissionComplete() {
    final currentIndex = _tabController.index;
    if (currentIndex < _diseases.length - 1) {
      _tabController.animateTo(currentIndex + 1);
    } else {
      _showAllSurveysCompletedDialog();
    }
  }

  void _showAllSurveysCompletedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.celebration, color: Colors.amber, size: 28),
            SizedBox(width: 12),
            Text(
              'Kú Àyẹyẹ!',
              style: TextStyle(
                color: AppTheme.darkGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'O ti parí gbogbo àwọn ìwádìí àìsàn. O ṣeun pupọ!',
          style: TextStyle(color: Colors.grey[700], fontSize: 15),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
              foregroundColor: Colors.white,
            ),
            child: Text('Parí'),
          ),
        ],
      ),
    );
  }

  String _extractUserFriendlyError(dynamic error) {
    final errorString = error.toString();
    if (errorString.contains('Cannot add new events after calling close'))
      return 'Ìgbésẹ̀ ìwádìí náà ní àbájáde. Jọ̀wọ́ gbìyànjú lẹ́ẹ̀sìn.';
    if (errorString.contains('No questions available'))
      return 'Àwọn ìbéèrè ìwádìí kò sí lòdí sì. Jọ̀wọ́ gbìyànjú lẹ́ẹ̀sìn.';
    if (errorString.contains('Manager disposed'))
      return 'Ìgbésẹ̀ ìwádìí náà ti kú. Jọ̀wọ́ bẹ̀rẹ̀ tuntun.';
    if (errorString.contains('RangeError'))
      return 'Àwọn ìbéèrè kò sí tó yẹ. Jọ̀wọ́ gbìyànjú lẹ́ẹ̀sìn.';
    return errorString
        .replaceAll('Bad state: ', '')
        .replaceAll('Exception: ', '');
  }

  String _getDiseaseName(int diseaseId) {
    return _diseases.firstWhere((disease) => disease['id'] == diseaseId)['name']
        as String;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightGreen,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: StreamBuilder<YorubaQuestion>(
        stream: _questionManager?.currentQuestionStream,
        initialData: _questionManager?.currentQuestion,
        builder: (context, snapshot) {
          final currentDisease = _diseases[_tabController.index];
          return Text(
            '${currentDisease['name']} Ìwádìí - Yorùbá',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 18,
              color: AppTheme.darkGreen,
            ),
          );
        },
      ),
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.darkGreen,
      elevation: 0,
      bottom: _buildDiseaseTabs(),
      actions: [
        // NEW: Hands-free mode toggle
        if (!_isInitializing &&
            _errorMessage == null &&
            _questionManager != null)
          _HandsFreeModeToggle(questionManager: _questionManager!),

        // Auto-play toggle
        if (!_isInitializing &&
            _errorMessage == null &&
            _questionManager != null)
          StreamBuilder<bool>(
            stream: _questionManager!.autoPlayStream,
            initialData: true,
            builder: (context, snapshot) {
              final isAutoPlay = snapshot.data ?? true;
              return IconButton(
                icon: Icon(
                  isAutoPlay ? Icons.volume_up : Icons.volume_off,
                  color: AppTheme.primaryGreen,
                ),
                onPressed: () => _questionManager!.toggleAutoPlay(),
                tooltip: isAutoPlay ? 'Tí ìtọ́jú wọlé' : 'Tí ìtọ́jú jáde',
              );
            },
          ),
      ],
    );
  }

  PreferredSizeWidget _buildDiseaseTabs() {
    return PreferredSize(
      preferredSize: Size.fromHeight(48.0),
      child: Container(
        color: AppTheme.lightGreen,
        child: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryGreen,
          unselectedLabelColor: Colors.grey[600],
          indicatorColor: AppTheme.primaryGreen,
          indicatorWeight: 3.0,
          labelStyle: TextStyle(fontWeight: FontWeight.w600),
          tabs: _diseases
              .map((disease) => Tab(text: disease['name'] as String))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_questionManager?.isDisposed ?? true && !_isInitializing) {
      _reinitializeManager();
    }
    if (_isInitializing) return _buildLoadingState();
    if (_errorMessage != null) return _buildErrorState();
    if (_questionManager == null || _questionManager!.questions.isEmpty)
      return _buildEmptyState();
    return _buildSurveyContent();
  }

  Widget _buildLoadingState() {
    final currentDisease = _diseases[_tabController.index];
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppTheme.primaryGreen),
          SizedBox(height: 16),
          Text(
            'Ì múlò wọlé ${currentDisease['name']} Ìwádìí...',
            style: TextStyle(fontSize: 16, color: AppTheme.darkGreen),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    final currentDisease = _diseases[_tabController.index];
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'Kò láti lọ wọlé ${currentDisease['name']} Ìwádìí',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkGreen,
              ),
            ),
            SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => _loadSurveyForDisease(_currentDiseaseId),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: Text('Gbìyànjú'),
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
          Icon(Icons.assignment_outlined, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'Kò sí ìbéèrè tí ó wà',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildSurveyContent() {
    return Column(
      children: [
        // NEW: Timer displays at top
        _TimerDisplayBar(questionManager: _questionManager!),

        _QuestionNavigator(questionManager: _questionManager!),
        _CompactProgressBar(questionManager: _questionManager!),
        Expanded(child: _QuestionContent(questionManager: _questionManager!)),
      ],
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _questionManager?.dispose();
    super.dispose();
  }
}

// ============================================================================
// NEW: HANDS-FREE MODE TOGGLE
// ============================================================================

class _HandsFreeModeToggle extends StatelessWidget {
  final QuestionManager questionManager;

  const _HandsFreeModeToggle({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<HandsFreeMode>(
      stream: questionManager.handsFreeModeStream,
      initialData: questionManager.handsFreeMode,
      builder: (context, snapshot) {
        final mode = snapshot.data ?? HandsFreeMode.fullyAutomatic;

        return PopupMenuButton<HandsFreeMode>(
          icon: Icon(
            _getIconForMode(mode),
            color: mode == HandsFreeMode.off
                ? Colors.grey[600]
                : AppTheme.primaryGreen,
          ),
          tooltip: 'Hands-Free Mode',
          onSelected: (newMode) => questionManager.setHandsFreeMode(newMode),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: HandsFreeMode.off,
              child: Row(
                children: [
                  Icon(Icons.pan_tool, color: Colors.grey[700], size: 20),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Manual',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Tap to record',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  if (mode == HandsFreeMode.off)
                    Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(
                        Icons.check,
                        color: AppTheme.primaryGreen,
                        size: 18,
                      ),
                    ),
                ],
              ),
            ),
            PopupMenuItem(
              value: HandsFreeMode.autoRecord,
              child: Row(
                children: [
                  Icon(Icons.mic, color: Colors.blue[700], size: 20),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Auto-Record',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Auto-start mic',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  if (mode == HandsFreeMode.autoRecord)
                    Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(
                        Icons.check,
                        color: AppTheme.primaryGreen,
                        size: 18,
                      ),
                    ),
                ],
              ),
            ),
            PopupMenuItem(
              value: HandsFreeMode.fullyAutomatic,
              child: Row(
                children: [
                  Icon(Icons.auto_mode, color: AppTheme.primaryGreen, size: 20),
                  SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fully Auto',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        'Hands-free flow',
                        style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  if (mode == HandsFreeMode.fullyAutomatic)
                    Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(
                        Icons.check,
                        color: AppTheme.primaryGreen,
                        size: 18,
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _getIconForMode(HandsFreeMode mode) {
    switch (mode) {
      case HandsFreeMode.off:
        return Icons.pan_tool;
      case HandsFreeMode.autoRecord:
        return Icons.mic;
      case HandsFreeMode.fullyAutomatic:
        return Icons.auto_mode;
    }
  }
}

// ============================================================================
// NEW: TIMER DISPLAY BAR
// ============================================================================

class _TimerDisplayBar extends StatelessWidget {
  final QuestionManager questionManager;

  const _TimerDisplayBar({required this.questionManager});

  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Current question timer
          Expanded(
            child: StreamBuilder<Duration?>(
              stream: questionManager.currentQuestionTimeStream,
              initialData: null,
              builder: (context, snapshot) {
                final duration = snapshot.data;
                return _TimerCard(
                  icon: Icons.timer_outlined,
                  label: 'Question Time',
                  time: _formatDuration(duration),
                  color: AppTheme.primaryGreen,
                );
              },
            ),
          ),

          SizedBox(width: 12),

          // Total survey timer
          Expanded(
            child: StreamBuilder<Duration?>(
              stream: questionManager.totalSurveyTimeStream,
              initialData: null,
              builder: (context, snapshot) {
                final duration = snapshot.data;
                return _TimerCard(
                  icon: Icons.access_time,
                  label: 'Total Time',
                  time: _formatDuration(duration),
                  color: AppTheme.accentGreen,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TimerCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String time;
  final Color color;

  const _TimerCard({
    required this.icon,
    required this.label,
    required this.time,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  time,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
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

// ============================================================================
// QUESTION NAVIGATOR (Updated with animations)
// ============================================================================

class _QuestionNavigator extends StatelessWidget {
  final QuestionManager questionManager;

  const _QuestionNavigator({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: StreamBuilder<YorubaQuestion>(
        stream: questionManager.currentQuestionStream,
        initialData: questionManager.currentQuestion,
        builder: (context, snapshot) {
          final allQuestions = questionManager.questions;
          final totalQuestions = allQuestions.length;
          final currentIndex = questionManager.currentQuestionNumber - 1;

          return LayoutBuilder(
            builder: (context, constraints) {
              final availableWidth = constraints.maxWidth;

              if (totalQuestions == 0) return SizedBox();

              final maxCircleSize = 36.0;
              final minCircleSize = 28.0;
              final minSpacing = 4.0;

              final safeAvailableWidth = availableWidth - 8.0;
              final totalRequiredSpacing = minSpacing * (totalQuestions - 1);
              final availableForCircles =
                  safeAvailableWidth - totalRequiredSpacing;
              final calculatedCircleSize = availableForCircles / totalQuestions;

              final circleSize = calculatedCircleSize.clamp(
                minCircleSize,
                maxCircleSize,
              );

              final totalUsedWidth =
                  (circleSize * totalQuestions) +
                  (minSpacing * (totalQuestions - 1));

              final finalCircleSize = totalUsedWidth <= safeAvailableWidth
                  ? circleSize
                  : (safeAvailableWidth - totalRequiredSpacing) /
                        totalQuestions;

              return Container(
                padding: EdgeInsets.symmetric(horizontal: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(totalQuestions, (index) {
                    final isAnswered = questionManager.isQuestionAnswered(
                      index,
                    );
                    final isCurrent = index == currentIndex;

                    final margin = index < totalQuestions - 1
                        ? EdgeInsets.only(right: minSpacing)
                        : EdgeInsets.zero;

                    return Container(
                      margin: margin,
                      child: _QuestionCircle(
                        number: index + 1,
                        isAnswered: isAnswered,
                        isCurrent: isCurrent,
                        size: finalCircleSize,
                        onTap: () => _navigateToQuestion(index, currentIndex),
                      ),
                    );
                  }),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _navigateToQuestion(int targetIndex, int currentIndex) {
    final diff = targetIndex - currentIndex;
    if (diff > 0) {
      for (int i = 0; i < diff; i++) questionManager.nextQuestion();
    } else if (diff < 0) {
      for (int i = 0; i < -diff; i++) questionManager.previousQuestion();
    }
  }
}

// Updated with animation
class _QuestionCircle extends StatefulWidget {
  final int number;
  final bool isAnswered;
  final bool isCurrent;
  final double size;
  final VoidCallback onTap;

  const _QuestionCircle({
    required this.number,
    required this.isAnswered,
    required this.isCurrent,
    required this.size,
    required this.onTap,
  });

  @override
  State<_QuestionCircle> createState() => _QuestionCircleState();
}

class _QuestionCircleState extends State<_QuestionCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(_QuestionCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isCurrent && !oldWidget.isCurrent) {
      _controller.forward().then((_) => _controller.reverse());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isAnswered
                ? AppTheme.accentGreen
                : (widget.isCurrent ? AppTheme.primaryGreen : Colors.grey[300]),
            border: Border.all(
              color: widget.isCurrent
                  ? AppTheme.primaryGreen
                  : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              if (widget.isCurrent)
                BoxShadow(
                  color: AppTheme.primaryGreen.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
            ],
          ),
          child: Center(
            child: widget.isAnswered
                ? Icon(
                    Icons.check,
                    color: Colors.white,
                    size: widget.size * 0.5,
                  )
                : Text(
                    '${widget.number}',
                    style: TextStyle(
                      color: widget.isCurrent ? Colors.white : Colors.grey[700],
                      fontSize: widget.size * 0.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// COMPACT PROGRESS BAR (Unchanged but optimized)
// ============================================================================

class _CompactProgressBar extends StatelessWidget {
  final QuestionManager questionManager;

  const _CompactProgressBar({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<YorubaQuestion>(
      stream: questionManager.currentQuestionStream,
      initialData: questionManager.currentQuestion,
      builder: (context, snapshot) {
        final allQuestions = questionManager.questions;
        final totalQuestions = allQuestions.length;
        final currentIndex = questionManager.currentQuestionNumber;
        final answeredCount = questionManager.getAnsweredQuestionsCount();
        final progress = totalQuestions > 0
            ? answeredCount / totalQuestions
            : 0.0;

        return Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.white,
          child: Row(
            children: [
              Text(
                'Ìbéèrè $currentIndex/$totalQuestions',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.darkGreen,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryGreen,
                  ),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              SizedBox(width: 12),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryGreen,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// QUESTION CONTENT (Updated with hands-free indicator)
// ============================================================================
class _QuestionContent extends StatelessWidget {
  final QuestionManager questionManager;

  const _QuestionContent({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Expanded(child: _QuestionDisplay(questionManager: questionManager)),
            _BottomControls(questionManager: questionManager),
          ],
        ),
        // POLISHED: Show recording button in BOTH manual AND fully automatic modes
        // (for emergency interrupt in hands-free mode)
        StreamBuilder<HandsFreeMode>(
          stream: questionManager.handsFreeModeStream,
          initialData: questionManager.handsFreeMode,
          builder: (context, snapshot) {
            final mode = snapshot.data ?? HandsFreeMode.fullyAutomatic;

            // Show button in:
            // 1. Manual mode (HandsFreeMode.off) - for normal recording
            // 2. Fully automatic mode (HandsFreeMode.fullyAutomatic) - for emergency interrupt
            if (mode == HandsFreeMode.off ||
                mode == HandsFreeMode.fullyAutomatic) {
              return _CircularRecordingButton(questionManager: questionManager);
            }
            return SizedBox.shrink();
          },
        ),
      ],
    );
  }
}
// ============================================================================
// QUESTION DISPLAY (Updated with modern animations)
// ============================================================================

class _QuestionDisplay extends StatelessWidget {
  final QuestionManager questionManager;

  const _QuestionDisplay({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<YorubaQuestion>(
      stream: questionManager.currentQuestionStream,
      initialData: questionManager.currentQuestion,
      builder: (context, questionSnapshot) {
        final question = questionSnapshot.data!;

        return StreamBuilder<List<YorubaAnswer>>(
          stream: questionManager.answersStream,
          initialData: questionManager.userAnswers,
          builder: (context, answersSnapshot) {
            return Container(
              color: AppTheme.lightGreen,
              child: ListView(
                padding: EdgeInsets.all(16),
                children: [
                  // NEW: Hands-free mode indicator
                  _HandsFreeModeIndicator(questionManager: questionManager),

                  _buildRecordingStatus(questionManager),
                  SizedBox(height: 16),
                  _buildQuestionText(question.questionText),
                  SizedBox(height: 12),
                  _buildUserAnswer(questionManager),
                  SizedBox(height: 16),
                  ..._buildOptions(
                    question.options,
                    questionManager,
                    question.id,
                  ),
                  SizedBox(height: 80),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildRecordingStatus(QuestionManager qm) {
    return StreamBuilder<bool>(
      stream: qm.isRecordingStream,
      initialData: false,
      builder: (context, recordingSnapshot) {
        return StreamBuilder<bool>(
          stream: qm.asrLoadingStream,
          initialData: false,
          builder: (context, loadingSnapshot) {
            final isRecording = recordingSnapshot.data!;
            final isLoading = loadingSnapshot.data!;

            if (isRecording) {
              return _AnimatedRecordingCard();
            } else if (isLoading) {
              return _AnimatedProcessingCard();
            }
            return SizedBox.shrink();
          },
        );
      },
    );
  }

  Widget _buildQuestionText(String text) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: AppTheme.darkGreen,
          ),
          textAlign: TextAlign.left,
        ),
      ),
    );
  }

  Widget _buildUserAnswer(QuestionManager qm) {
    return StreamBuilder<String>(
      stream: qm.userAnswerStream,
      initialData: '',
      builder: (context, snapshot) {
        final answerText = snapshot.data ?? '';
        if (answerText.isEmpty) return SizedBox.shrink();

        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: Duration(milliseconds: 300),
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.scale(scale: 0.9 + (0.1 * value), child: child),
            );
          },
          child: Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.mic, color: AppTheme.primaryGreen, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'O sọ: "$answerText"',
                    style: TextStyle(
                      color: AppTheme.primaryGreen,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildOptions(
    List<String> options,
    QuestionManager qm,
    int questionId,
  ) {
    final currentAnswer = qm.userAnswers
        .where((answer) => answer.questionId == questionId)
        .firstOrNull;

    return options.asMap().entries.map((entry) {
      final index = entry.key;
      final option = entry.value;
      final isSelected = currentAnswer?.answerText == option;

      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: Duration(milliseconds: 300 + (index * 50)),
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(50 * (1 - value), 0),
              child: child,
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.only(bottom: 8),
          child: Material(
            color: isSelected ? AppTheme.primaryGreen : Colors.white,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => qm.handleButtonAnswer(option),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryGreen
                        : Colors.grey[300]!,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 15,
                          color: isSelected ? Colors.white : AppTheme.darkGreen,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(Icons.check, color: Colors.white, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();
  }
}

// ============================================================================
// NEW: HANDS-FREE MODE INDICATOR
// ============================================================================

class _HandsFreeModeIndicator extends StatelessWidget {
  final QuestionManager questionManager;

  const _HandsFreeModeIndicator({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<HandsFreeMode>(
      stream: questionManager.handsFreeModeStream,
      initialData: questionManager.handsFreeMode,
      builder: (context, snapshot) {
        final mode = snapshot.data ?? HandsFreeMode.fullyAutomatic;

        if (mode == HandsFreeMode.off) return SizedBox.shrink();

        return Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppTheme.accentGreen.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.accentGreen.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                mode == HandsFreeMode.fullyAutomatic
                    ? Icons.auto_mode
                    : Icons.mic,
                color: AppTheme.accentGreen,
                size: 16,
              ),
              SizedBox(width: 8),
              Text(
                mode == HandsFreeMode.fullyAutomatic
                    ? '🤖 Fully Automatic Mode'
                    : '🎙️ Auto-Recording Mode',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.accentGreen,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================================
// NEW: ANIMATED STATUS CARDS
// ============================================================================

class _AnimatedRecordingCard extends StatefulWidget {
  @override
  State<_AnimatedRecordingCard> createState() => _AnimatedRecordingCardState();
}

class _AnimatedRecordingCardState extends State<_AnimatedRecordingCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _pulseAnimation,
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryGreen.withOpacity(0.2),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(Icons.mic, color: AppTheme.primaryGreen, size: 20),
            SizedBox(width: 8),
            Text(
              'Ìtọ́jú...',
              style: TextStyle(
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.w600,
              ),
            ),
            Spacer(),
            _RecordingWaveform(),
          ],
        ),
      ),
    );
  }
}

class _RecordingWaveform extends StatefulWidget {
  @override
  State<_RecordingWaveform> createState() => _RecordingWaveformState();
}

class _RecordingWaveformState extends State<_RecordingWaveform>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(4, (index) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final value = ((_controller.value + (index * 0.2)) % 1.0);
            final height = 4 + (12 * value);

            return Container(
              margin: EdgeInsets.only(left: 3),
              width: 3,
              height: height,
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          },
        );
      }),
    );
  }
}

class _AnimatedProcessingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppTheme.primaryGreen,
            ),
          ),
          SizedBox(width: 8),
          Text(
            'Ìṣòro...',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.darkGreen,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// CIRCULAR RECORDING BUTTON (For manual mode only)
// ============================================================================

class _CircularRecordingButton extends StatelessWidget {
  final QuestionManager questionManager;

  const _CircularRecordingButton({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final bottomPosition = screenHeight * 0.22;

    return Positioned(
      right: 16,
      bottom: bottomPosition,
      child: StreamBuilder<bool>(
        stream: questionManager.isRecordingStream,
        initialData: false,
        builder: (context, snapshot) {
          final isRecording = snapshot.data ?? false;
          return GestureDetector(
            onTap: () async {
              if (isRecording) {
                questionManager.stopVoiceInput();
              } else {
                await questionManager.stop();
                questionManager.startVoiceInput();
              }
            },
            child: _RecordButton(isRecording: isRecording),
          );
        },
      ),
    );
  }
}

class _RecordButton extends StatefulWidget {
  final bool isRecording;
  const _RecordButton({required this.isRecording});
  @override
  State<_RecordButton> createState() => _RecordButtonState();
}

class _RecordButtonState extends State<_RecordButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    );
    if (widget.isRecording) _controller.repeat();
  }

  @override
  void didUpdateWidget(_RecordButton old) {
    super.didUpdateWidget(old);
    if (widget.isRecording && !old.isRecording) {
      _controller.repeat();
    } else if (!widget.isRecording && old.isRecording) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        if (widget.isRecording) ...[
          _buildWave(0.0),
          _buildWave(0.33),
          _buildWave(0.66),
        ],
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isRecording
                ? AppTheme.primaryGreen
                : Colors.grey[400],
            boxShadow: [
              BoxShadow(
                color:
                    (widget.isRecording
                            ? AppTheme.primaryGreen
                            : Colors.grey[400]!)
                        .withOpacity(0.3),
                blurRadius: 12,
              ),
            ],
          ),
          child: Icon(Icons.mic, color: Colors.white, size: 28),
        ),
      ],
    );
  }

  Widget _buildWave(double delay) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final value = (_controller.value + delay) % 1.0;
        return Container(
          width: 64 + (value * 40),
          height: 64 + (value * 40),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.primaryGreen.withOpacity(0.5 * (1 - value)),
              width: 2,
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// BOTTOM CONTROLS (Unchanged)
// ============================================================================

class _BottomControls extends StatelessWidget {
  final QuestionManager questionManager;

  const _BottomControls({required this.questionManager});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      left: false,
      right: false,
      minimum: EdgeInsets.only(bottom: 8.0),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: StreamBuilder<bool>(
          stream: questionManager.isPlayingStream,
          initialData: false,
          builder: (context, playingSnapshot) {
            return StreamBuilder<bool>(
              stream: questionManager.isLoadingStream,
              initialData: false,
              builder: (context, loadingSnapshot) {
                final isPlaying = playingSnapshot.data!;
                final isLoading = loadingSnapshot.data!;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _ControlButton(
                      icon: Icons.skip_previous,
                      onPressed: questionManager.previousQuestion,
                    ),
                    isLoading
                        ? SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppTheme.primaryGreen,
                              ),
                            ),
                          )
                        : _ControlButton(
                            icon: isPlaying ? Icons.stop : Icons.play_arrow,
                            onPressed: isPlaying
                                ? questionManager.stop
                                : questionManager.replayCurrentQuestion,
                            isPrimary: true,
                          ),
                    _ControlButton(
                      icon: Icons.skip_next,
                      onPressed: questionManager.nextQuestion,
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _ControlButton({
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isPrimary ? AppTheme.primaryGreen : Colors.grey[200],
      ),
      child: IconButton(
        icon: Icon(icon, color: isPrimary ? Colors.white : Colors.grey[700]),
        onPressed: onPressed,
      ),
    );
  }
}
