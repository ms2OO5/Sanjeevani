import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Import your l10n files
// import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class HealthStatusScreen extends StatefulWidget {
  final String userName;
  final String phone;
  final Map bankData;

  const HealthStatusScreen({
    Key? key,
    required this.userName,
    required this.phone,
    required this.bankData,
  }) : super(key: key);

  @override
  State<HealthStatusScreen> createState() => _HealthStatusScreenState();
}

class _HealthStatusScreenState extends State<HealthStatusScreen>
    with TickerProviderStateMixin {

  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late AnimationController _celebrationController;

  int _currentPage = 0;
  final PageController _pageController = PageController();
  bool _showResults = false;
  bool _isLoading = false;
  String _selectedLanguage = 'en';
  bool _hasUnsavedProgress = false;
  int? _previousHealthScore;

  // Enhanced question structure with l10n keys
  final List<Map<String, dynamic>> _questionTemplates = [
    {
      'key': 'energy',
      'type': 'scale',
      'options_keys': ['veryLow', 'low', 'moderate', 'high', 'veryHigh'],
      'scores': [1, 2, 3, 4, 5],
    },
    {
      'key': 'sleep',
      'type': 'scale',
      'options_keys': ['lessThan5', 'fiveToSix', 'sixToSeven', 'sevenToEight', 'eightPlus'],
      'scores': [1, 2, 3, 5, 4],
    },
    {
      'key': 'exercise',
      'type': 'scale',
      'options_keys': ['zeroDays', 'oneTwoDays', 'threeFourDays', 'fiveSixDays', 'sevenDays'],
      'scores': [1, 2, 3, 4, 5],
    },
    {
      'key': 'stress',
      'type': 'scale',
      'options_keys': ['veryHigh', 'high', 'moderate', 'low', 'veryLow'],
      'scores': [1, 2, 3, 4, 5],
    },
    {
      'key': 'nutrition',
      'type': 'scale',
      'options_keys': ['zeroServings', 'oneToTwo', 'threeToFour', 'fiveToSix', 'sevenPlus'],
      'scores': [1, 2, 3, 4, 5],
    },
    {
      'key': 'conditions',
      'type': 'multiple_with_input',
      'options_keys': ['diabetes', 'hypertension', 'heartDisease', 'asthma', 'arthritis', 'other', 'none'],
      'allow_input': true,
      'input_hint_key': 'conditionHint',
    },
    {
      'key': 'medications',
      'type': 'input',
      'input_hint_key': 'medicationHint',
    },
    {
      'key': 'mentalHealth',
      'type': 'scale',
      'options_keys': ['veryPoor', 'poor', 'fair', 'good', 'excellent'],
      'scores': [1, 2, 3, 4, 5],
    },
    {
      'key': 'water',
      'type': 'scale',
      'options_keys': ['lessThanTwoCups', 'twoToFour', 'fourToSix', 'sixToEight', 'eightCupsPlus'],
      'scores': [1, 2, 3, 4, 5],
    },
    {
      'key': 'symptoms',
      'type': 'multiple_with_input',
      'options_keys': ['headache', 'fatigue', 'nausea', 'pain', 'dizziness', 'other', 'none'],
      'allow_input': true,
      'input_hint_key': 'symptomsHint',
    }
  ];

  // Fallback translations (will be replaced by actual l10n)
  final Map<String, Map<String, String>> _fallbackTranslations = {
    'en': {
      'healthTitle': 'Health Status',
      'question': 'Question',
      'of': 'of',
      'healthTipsTitle': 'AI Health Tips',
      'retakeSurvey': 'Retake Survey',
      'trackMore': 'Track More',
      'healthStatus': 'Health Status',
      'excellent': 'Excellent',
      'good': 'Good',
      'fair': 'Fair',
      'needsImprovement': 'Needs Improvement',
      'loading': 'Analyzing your health data...',
      'next': 'Next',
      'surveyCompleteMessage': 'Great! Your health assessment is complete.',
      'healthImprovement': 'Your health score has improved!',

      // Questions
      'energyQuestion': 'How would you rate your overall energy level today?',
      'sleepQuestion': 'How many hours did you sleep last night?',
      'exerciseQuestion': 'How many days did you exercise this week?',
      'stressQuestion': 'What is your current stress level?',
      'nutritionQuestion': 'How many servings of fruits/vegetables did you eat today?',
      'conditionsQuestion': 'Do you have any existing health conditions?',
      'medicationsQuestion': 'Are you currently taking any medications?',
      'mentalHealthQuestion': 'How would you rate your mental well-being today?',
      'waterQuestion': 'How much water did you drink today?',
      'symptomsQuestion': 'Any symptoms you experienced today?',

      // Options
      'veryLow': 'Very Low', 'low': 'Low', 'moderate': 'Moderate', 'high': 'High', 'veryHigh': 'Very High',
      'lessThan5': 'Less than 5', 'fiveToSix': '5-6 hours', 'sixToSeven': '6-7 hours',
      'sevenToEight': '7-8 hours', 'eightPlus': '8+ hours',
      'zeroDays': '0 days', 'oneTwoDays': '1-2 days', 'threeFourDays': '3-4 days',
      'fiveSixDays': '5-6 days', 'sevenDays': '7 days',
      'zeroServings': '0 servings', 'oneToTwo': '1-2 servings', 'threeToFour': '3-4 servings',
      'fiveToSix': '5-6 servings', 'sevenPlus': '7+ servings',
      'diabetes': 'Diabetes', 'hypertension': 'Hypertension', 'heartDisease': 'Heart Disease',
      'asthma': 'Asthma', 'arthritis': 'Arthritis', 'other': 'Other', 'none': 'None',
      'veryPoor': 'Very Poor', 'poor': 'Poor', 'fair': 'Fair', 'good': 'Good', 'excellent': 'Excellent',
      'lessThanTwoCups': 'Less than 2 cups', 'twoToFour': '2-4 cups', 'fourToSix': '4-6 cups',
      'sixToEight': '6-8 cups', 'eightCupsPlus': '8+ cups',
      'headache': 'Headache', 'fatigue': 'Fatigue', 'nausea': 'Nausea', 'pain': 'Pain', 'dizziness': 'Dizziness',

      // Hints
      'medicationHint': 'List your current medications (optional)...',
      'conditionHint': 'Please specify your condition...',
      'symptomsHint': 'Describe your symptoms...',
    },
    'hi': {
      'healthTitle': 'स्वास्थ्य स्थिति',
      'question': 'प्रश्न',
      'of': 'का',
      'healthTipsTitle': 'AI स्वास्थ्य सुझाव',
      'retakeSurvey': 'सर्वे फिर से करें',
      'trackMore': 'और ट्रैक करें',
      'healthStatus': 'स्वास्थ्य स्थिति',
      'excellent': 'उत्कृष्ट',
      'good': 'अच्छा',
      'fair': 'ठीक',
      'needsImprovement': 'सुधार की आवश्यकता',
      'loading': 'आपके स्वास्थ्य डेटा का विश्लेषण...',
      'next': 'अगला',
      'surveyCompleteMessage': 'बढ़िया! आपका स्वास्थ्य मूल्यांकन पूरा हो गया।',
      'healthImprovement': 'आपका स्वास्थ्य स्कोर में सुधार हुआ है!',

      // Questions in Hindi
      'energyQuestion': 'आज आप अपने समग्र ऊर्जा स्तर को कैसे रेट करेंगे?',
      'sleepQuestion': 'कल रात आपने कितने घंटे सोया?',
      'exerciseQuestion': 'इस हफ्ते आपने कितने दिन व्यायाम किया?',
      'stressQuestion': 'आपका वर्तमान तनाव स्तर क्या है?',
      'nutritionQuestion': 'आज आपने कितने फल/सब्जियां खाईं?',
      'conditionsQuestion': 'क्या आपको कोई मौजूदा स्वास्थ्य समस्या है?',
      'medicationsQuestion': 'क्या आप वर्तमान में कोई दवाई ले रहे हैं?',
      'mentalHealthQuestion': 'आज आप अपनी मानसिक स्वास्थ्य को कैसे रेट करेंगे?',
      'waterQuestion': 'आज आपने कितना पानी पिया?',
      'symptomsQuestion': 'आज आपने कोई लक्षण महसूस किए?',

      // Options in Hindi
      'veryLow': 'बहुत कम', 'low': 'कम', 'moderate': 'मध्यम', 'high': 'अच्छा', 'veryHigh': 'बहुत अच्छा',
      'lessThan5': '5 से कम', 'fiveToSix': '5-6 घंटे', 'sixToSeven': '6-7 घंटे',
      'sevenToEight': '7-8 घंटे', 'eightPlus': '8+ घंटे',
      'zeroDays': '0 दिन', 'oneTwoDays': '1-2 दिन', 'threeFourDays': '3-4 दिन',
      'fiveSixDays': '5-6 दिन', 'sevenDays': '7 दिन',
      'diabetes': 'मधुमेह', 'hypertension': 'उच्च रक्तचाप', 'heartDisease': 'हृदय रोग',
      'asthma': 'अस्थमा', 'arthritis': 'गठिया', 'other': 'अन्य', 'none': 'कोई नहीं',

      'medicationHint': 'अपनी वर्तमान दवाइयों की सूची बनाएं (वैकल्पिक)...',
      'conditionHint': 'कृपया अपनी स्थिति बताएं...',
      'symptomsHint': 'अपने लक्षणों का वर्णन करें...',
    },
    'pa': {
      'healthTitle': 'ਸਿਹਤ ਦੀ ਸਥਿਤੀ',
      'question': 'ਸਵਾਲ',
      'of': 'ਦਾ',
      'healthTipsTitle': 'AI ਸਿਹਤ ਸੁਝਾਅ',
      'retakeSurvey': 'ਸਰਵੇ ਦੁਬਾਰਾ ਕਰੋ',
      'trackMore': 'ਹੋਰ ਟ੍ਰੈਕ ਕਰੋ',
      'healthStatus': 'ਸਿਹਤ ਸਥਿਤੀ',
      'excellent': 'ਸ਼ਾਨਦਾਰ',
      'good': 'ਚੰਗਾ',
      'fair': 'ਠੀਕ',
      'needsImprovement': 'ਸੁਧਾਰ ਦੀ ਲੋੜ',
      'loading': 'ਤੁਹਾਡੇ ਸਿਹਤ ਡੇਟਾ ਦਾ ਵਿਸ਼ਲੇਸ਼ਣ...',
      'next': 'ਅੱਗੇ',
      'surveyCompleteMessage': 'ਵਧੀਆ! ਤੁਹਾਡਾ ਸਿਹਤ ਮੁਲਾਂਕਣ ਪੂਰਾ ਹੋ ਗਿਆ।',
      'healthImprovement': 'ਤੁਹਾਡਾ ਸਿਹਤ ਸਕੋਰ ਵਿੱਚ ਸੁਧਾਰ ਹੋਇਆ ਹੈ!',

      'diabetes': 'ਸ਼ੂਗਰ', 'hypertension': 'ਉੱਚ ਬਲੱਡ ਪ੍ਰੈਸ਼ਰ', 'heartDisease': 'ਦਿਲ ਦੀ ਬਿਮਾਰੀ',
      'asthma': 'ਦਮਾ', 'arthritis': 'ਗਠੀਆ', 'other': 'ਹੋਰ', 'none': 'ਕੋਈ ਨਹੀਂ',
    }
  };

  List<Map<String, dynamic>> _answers = [];
  int _healthScore = 0;
  String _healthStatus = '';
  Color _healthColor = Colors.grey;
  List<String> _aiTips = [];
  Map<String, dynamic> _healthData = {};
  List<String> _selectedConditions = [];
  Map<int, String> _inputAnswers = {};
  Map<int, List<String>> _multipleAnswers = {};

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _detectLanguage();
    _loadSavedProgress();
    _loadHealthData();
  }

  void _initializeControllers() {
    _fadeController = AnimationController(vsync: this, duration: Duration(milliseconds: 800));
    _slideController = AnimationController(vsync: this, duration: Duration(milliseconds: 600));
    _pulseController = AnimationController(vsync: this, duration: Duration(seconds: 2))..repeat(reverse: true);
    _celebrationController = AnimationController(vsync: this, duration: Duration(milliseconds: 1500));
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _pulseController.dispose();
    _celebrationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // Get localized string (fallback to internal translations)
  String _getString(String key) {
    // TODO: Replace with actual AppLocalizations.of(context)!.key when l10n is set up
    return _fallbackTranslations[_selectedLanguage]?[key] ??
        _fallbackTranslations['en']?[key] ??
        key;
  }

  void _detectLanguage() {
    // TODO: Get from app locale when l10n is properly set up
    // final locale = Localizations.localeOf(context);
    // _selectedLanguage = locale.languageCode;
    _selectedLanguage = 'en'; // Default for now
  }

  // Save progress to SharedPreferences
  Future<void> _saveProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final progressData = {
        'user_phone': widget.phone,
        'current_page': _currentPage,
        'answers': _answers.map((a) => jsonEncode(a)).toList(),
        'input_answers': _inputAnswers.map((k, v) => MapEntry(k.toString(), v)),
        'multiple_answers': _multipleAnswers.map((k, v) => MapEntry(k.toString(), v)),
        'selected_conditions': _selectedConditions,
        'selected_language': _selectedLanguage,
        'timestamp': DateTime.now().toIso8601String(),
      };

      await prefs.setString('health_survey_progress_${widget.phone}', jsonEncode(progressData));
      _hasUnsavedProgress = true;
    } catch (e) {
      print('Error saving progress: $e');
    }
  }

  // Load saved progress from SharedPreferences
  Future<void> _loadSavedProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final progressJson = prefs.getString('health_survey_progress_${widget.phone}');

      if (progressJson != null) {
        final progressData = jsonDecode(progressJson) as Map<String, dynamic>;
        final timestamp = DateTime.parse(progressData['timestamp']);

        // Load progress if it's less than 24 hours old and not completed
        if (DateTime.now().difference(timestamp).inHours < 24 && !_showResults) {
          setState(() {
            _currentPage = progressData['current_page'] ?? 0;
            _selectedLanguage = progressData['selected_language'] ?? 'en';

            // Restore answers
            if (progressData['answers'] != null) {
              _answers = (progressData['answers'] as List)
                  .map((a) => jsonDecode(a) as Map<String, dynamic>)
                  .toList();
            }

            // Restore input answers
            if (progressData['input_answers'] != null) {
              _inputAnswers = Map<int, String>.from(
                  (progressData['input_answers'] as Map).map(
                          (k, v) => MapEntry(int.parse(k), v as String)
                  )
              );
            }

            // Restore multiple answers
            if (progressData['multiple_answers'] != null) {
              _multipleAnswers = Map<int, List<String>>.from(
                  (progressData['multiple_answers'] as Map).map(
                          (k, v) => MapEntry(int.parse(k), List<String>.from(v))
                  )
              );
            }

            _selectedConditions = List<String>.from(progressData['selected_conditions'] ?? []);
            _hasUnsavedProgress = true;
          });

          // Navigate to saved page
          if (_currentPage > 0) {
            _pageController.animateToPage(_currentPage,
                duration: Duration(milliseconds: 300), curve: Curves.easeInOut);
          }
        }
      }
    } catch (e) {
      print('Error loading saved progress: $e');
    }
  }

  // Clear saved progress
  Future<void> _clearSavedProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('health_survey_progress_${widget.phone}');
      _hasUnsavedProgress = false;
    } catch (e) {
      print('Error clearing progress: $e');
    }
  }

  Future<void> _loadHealthData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('health_status')
          .doc(widget.phone)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data()!;
        final lastUpdate = DateTime.parse(data['last_updated'] ?? '2000-01-01');
        final daysSinceUpdate = DateTime.now().difference(lastUpdate).inDays;

        // Show results if last survey was within 7 days and no unsaved progress
        if (daysSinceUpdate < 7 && !_hasUnsavedProgress) {
          setState(() {
            _healthData = data;
            _showResults = true;
            _previousHealthScore = data['health_score'];
            _calculateHealthScore();
          });
        }
      }
    } catch (e) {
      print('Error loading health data: $e');
    }
  }

  void _calculateHealthScore() {
    if (_answers.isEmpty && _healthData.isEmpty) return;

    double totalScore = 0;
    int scaleQuestions = 0;

    List<Map<String, dynamic>> answers = _answers.isEmpty ?
    List<Map<String, dynamic>>.from(_healthData['detailed_answers'] ?? []) :
    _answers;

    for (var answer in answers) {
      if (answer['type'] == 'scale' && answer['score'] != null) {
        totalScore += answer['score'];
        scaleQuestions++;
      }
    }

    if (scaleQuestions > 0) {
      _healthScore = ((totalScore / scaleQuestions) * 20).round();
    }

    // Update health status with localization
    if (_healthScore >= 80) {
      _healthStatus = _getString('excellent');
      _healthColor = Colors.green;
    } else if (_healthScore >= 60) {
      _healthStatus = _getString('good');
      _healthColor = Colors.blue;
    } else if (_healthScore >= 40) {
      _healthStatus = _getString('fair');
      _healthColor = Colors.orange;
    } else {
      _healthStatus = _getString('needsImprovement');
      _healthColor = Colors.red;
    }

    _getAIHealthTips();
  }

  Future<void> _getAIHealthTips() async {
    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("http://192.168.1.207:8000/health_tips"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "user_id": widget.phone,
          "health_score": _healthScore,
          "answers": _answers,
          "language": _selectedLanguage,
          "conditions": _selectedConditions,
          "medications": _inputAnswers[6] ?? '',
          "symptoms": _multipleAnswers[9] ?? [],
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _aiTips = List<String>.from(data['tips'] ?? _getDefaultTips());
        });
      } else {
        setState(() {
          _aiTips = _getDefaultTips();
        });
      }
    } catch (e) {
      print("Error getting AI tips: $e");
      setState(() {
        _aiTips = _getDefaultTips();
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<String> _getDefaultTips() {
    if (_selectedLanguage == 'hi') {
      return [
        '💧 दिन में 8-10 गिलास पानी पिएं',
        '🏃‍♂️ रोजाना 30 मिनट व्यायाम करें',
        '🥗 संतुलित आहार लें',
        '😴 7-8 घंटे की नींद लें',
        '🧘‍♂️ तनाव कम करने के लिए ध्यान करें',
      ];
    } else if (_selectedLanguage == 'pa') {
      return [
        '💧 ਦਿਨ ਵਿੱਚ 8-10 ਗਲਾਸ ਪਾਣੀ ਪੀਓ',
        '🏃‍♂️ ਰੋਜ਼ਾਨਾ 30 ਮਿੰਟ ਕਸਰਤ ਕਰੋ',
        '🥗 ਸੰਤੁਲਿਤ ਆਹਾਰ ਲਓ',
        '😴 7-8 ਘੰਟੇ ਦੀ ਨੀਂਦ ਲਓ',
        '🧘‍♂️ ਤਣਾਅ ਘਟਾਉਣ ਲਈ ਧਿਆਨ ਕਰੋ',
      ];
    } else {
      return [
        '💧 Drink 8-10 glasses of water daily',
        '🏃‍♂️ Exercise for 30 minutes daily',
        '🥗 Eat a balanced diet',
        '😴 Get 7-8 hours of sleep',
        '🧘‍♂️ Practice meditation to reduce stress',
      ];
    }
  }

  Future<void> _saveHealthData() async {
    try {
      await FirebaseFirestore.instance
          .collection('health_status')
          .doc(widget.phone)
          .set({
        'user_name': widget.userName,
        'phone': widget.phone,
        'detailed_answers': _answers,
        'input_answers': _inputAnswers,
        'multiple_answers': _multipleAnswers,
        'selected_conditions': _selectedConditions,
        'health_score': _healthScore,
        'health_status': _healthStatus,
        'ai_tips': _aiTips,
        'language': _selectedLanguage,
        'timestamp': FieldValue.serverTimestamp(),
        'last_updated': DateTime.now().toIso8601String(),
        'next_survey_due': DateTime.now().add(Duration(days: 7)).toIso8601String(),
        'previous_score': _previousHealthScore,
        'improvement': _previousHealthScore != null ? _healthScore - _previousHealthScore! : 0,
      });

      // Save daily tracking entry
      await FirebaseFirestore.instance
          .collection('health_tracking')
          .doc(widget.phone)
          .collection('daily_entries')
          .doc(DateTime.now().toIso8601String().split('T')[0])
          .set({
        'date': DateTime.now().toIso8601String(),
        'health_score': _healthScore,
        'answers': _answers,
        'conditions': _selectedConditions,
        'symptoms': _multipleAnswers[9] ?? [],
      });

      // Clear saved progress after successful save
      _clearSavedProgress();

    } catch (e) {
      print('Error saving health data: $e');
    }
  }

  void _answerQuestion(dynamic answer) async {
    final questionTemplate = _questionTemplates[_currentPage];
    Map<String, dynamic> answerData = {
      'question_index': _currentPage,
      'question_key': questionTemplate['key'],
      'question': _getString('${questionTemplate['key']}Question'),
      'type': questionTemplate['type'],
      'answer': answer,
      'timestamp': DateTime.now().toIso8601String(),
    };

    if (questionTemplate['type'] == 'scale') {
      answerData['score'] = questionTemplate['scores'][answer];
    } else if (questionTemplate['type'] == 'multiple_with_input') {
      if (answer is List) {
        _multipleAnswers[_currentPage] = List<String>.from(answer);
        if (answer.contains(_getString('other')) && _inputAnswers.containsKey(_currentPage)) {
          answerData['custom_input'] = _inputAnswers[_currentPage];
        }
      }
    } else if (questionTemplate['type'] == 'input') {
      _inputAnswers[_currentPage] = answer;
    }

    if (_currentPage < _answers.length) {
      _answers[_currentPage] = answerData;
    } else {
      _answers.add(answerData);
    }

    // Save progress after each answer
    await _saveProgress();

    if (_currentPage < _questionTemplates.length - 1) {
      setState(() => _currentPage++);
      _pageController.nextPage(duration: Duration(milliseconds: 300), curve: Curves.easeInOut);
    } else {
      // Survey completed
      _calculateHealthScore();
      await _saveHealthData();

      // Show celebration if health improved
      if (_previousHealthScore != null && _healthScore > _previousHealthScore!) {
        _celebrationController.forward();
      }

      setState(() => _showResults = true);
      _slideController.forward();
    }
  }

  Widget _buildQuestionScreen() {
    if (_currentPage >= _questionTemplates.length) return Container();

    final questionTemplate = _questionTemplates[_currentPage];
    final questionText = _getString('${questionTemplate['key']}Question');

    return AnimatedBuilder(
      animation: _fadeController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeController,
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                // Enhanced Progress Indicator
                Container(
                  margin: EdgeInsets.only(bottom: 30),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${_getString('question')} ${_currentPage + 1} ${_getString('of')} ${_questionTemplates.length}',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.blue.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (_hasUnsavedProgress)
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.orange.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Progress Saved',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.orange.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (_currentPage + 1) / _questionTemplates.length,
                          backgroundColor: Colors.grey.shade300,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade600),
                          minHeight: 8,
                        ),
                      ),
                    ],
                  ),
                ),

                // Enhanced Question Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade50, Colors.white],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.shade100,
                        blurRadius: 15,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _getQuestionIcon(questionTemplate['key']),
                        size: 32,
                        color: Colors.blue.shade600,
                      ),
                      SizedBox(height: 16),
                      Text(
                        questionText,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          height: 1.4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 30),

                // Question Content
                Expanded(
                  child: _buildQuestionContent(questionTemplate),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getQuestionIcon(String questionKey) {
    switch (questionKey) {
      case 'energy': return Icons.battery_charging_full;
      case 'sleep': return Icons.bedtime;
      case 'exercise': return Icons.fitness_center;
      case 'stress': return Icons.psychology;
      case 'nutrition': return Icons.restaurant;
      case 'conditions': return Icons.medical_services;
      case 'medications': return Icons.medication;
      case 'mentalHealth': return Icons.mood;
      case 'water': return Icons.local_drink;
      case 'symptoms': return Icons.sick;
      default: return Icons.help_outline;
    }
  }

  Widget _buildQuestionContent(Map<String, dynamic> questionTemplate) {
    switch (questionTemplate['type']) {
      case 'scale':
        return _buildScaleQuestion(questionTemplate);
      case 'multiple_with_input':
        return _buildMultipleWithInputQuestion(questionTemplate);
      case 'input':
        return _buildInputQuestion(questionTemplate);
      default:
        return Container();
    }
  }

  Widget _buildScaleQuestion(Map<String, dynamic> questionTemplate) {
    final options = questionTemplate['options_keys'] as List<String>;

    return ListView.builder(
      itemCount: options.length,
      itemBuilder: (context, index) {
        final optionText = _getString(options[index]);

        return Container(
          margin: EdgeInsets.only(bottom: 16),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _answerQuestion(index),
              borderRadius: BorderRadius.circular(15),
              child: Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey.shade300),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.blue.shade300, width: 2),
                      ),
                      child: Center(
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.blue.shade300,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        optionText,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, color: Colors.grey.shade400, size: 16),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMultipleWithInputQuestion(Map<String, dynamic> questionTemplate) {
    List<String> selectedOptions = _multipleAnswers[_currentPage] ?? [];
    final options = questionTemplate['options_keys'] as List<String>;

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: options.length,
            itemBuilder: (context, index) {
              final optionKey = options[index];
              final optionText = _getString(optionKey);
              final isSelected = selectedOptions.contains(optionText);

              return Container(
                margin: EdgeInsets.only(bottom: 12),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          selectedOptions.remove(optionText);
                        } else {
                          if (optionKey == 'none') {
                            selectedOptions.clear();
                          } else {
                            selectedOptions.remove(_getString('none'));
                          }
                          selectedOptions.add(optionText);
                        }
                        _multipleAnswers[_currentPage] = selectedOptions;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.blue.shade50 : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? Colors.blue.shade300 : Colors.grey.shade300,
                          width: isSelected ? 2 : 1,
                        ),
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
                          AnimatedContainer(
                            duration: Duration(milliseconds: 200),
                            child: Icon(
                              isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                              color: isSelected ? Colors.blue.shade600 : Colors.grey.shade400,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              optionText,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        if (selectedOptions.contains(_getString('other')) && questionTemplate['allow_input'] == true)
          Container(
            margin: EdgeInsets.only(top: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: _getString(questionTemplate['input_hint_key']),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.blue.shade600),
                ),
                contentPadding: EdgeInsets.all(16),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
              onChanged: (value) {
                _inputAnswers[_currentPage] = value;
              },
            ),
          ),

        SizedBox(height: 20),

        if (selectedOptions.isNotEmpty)
          Container(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _answerQuestion(selectedOptions),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                padding: EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 2,
              ),
              child: Text(
                _getString('next'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildInputQuestion(Map<String, dynamic> questionTemplate) {
    return Column(
      children: [
        Expanded(
          child: Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: TextField(
              decoration: InputDecoration(
                hintText: _getString(questionTemplate['input_hint_key']),
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey.shade600),
              ),
              maxLines: 6,
              style: TextStyle(fontSize: 16),
              onChanged: (value) {
                _inputAnswers[_currentPage] = value;
              },
            ),
          ),
        ),

        SizedBox(height: 20),

        Container(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _answerQuestion(_inputAnswers[_currentPage] ?? ''),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade600,
              padding: EdgeInsets.symmetric(vertical: 16, horizontal: 32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 2,
            ),
            child: Text(
              _getString('next'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsScreen() {
    return AnimatedBuilder(
      animation: _slideController,
      builder: (context, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic)),
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Completion Message
                    if (!_isLoading)
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.green.shade50, Colors.blue.shade50],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.green.shade200),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.celebration, size: 32, color: Colors.green.shade600),
                            SizedBox(height: 8),
                            Text(
                              _getString('surveyCompleteMessage'),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade800,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (_previousHealthScore != null && _healthScore > _previousHealthScore!)
                              Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  '${_getString('healthImprovement')} (+${_healthScore - _previousHealthScore!} points)',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.green.shade700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                    SizedBox(height: 20),

                    if (_isLoading)
                      Container(
                        padding: EdgeInsets.all(40),
                        child: Column(
                          children: [
                            ScaleTransition(
                              scale: Tween(begin: 0.8, end: 1.2).animate(
                                  CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut)
                              ),
                              child: CircularProgressIndicator(
                                color: Colors.blue.shade600,
                                strokeWidth: 4,
                              ),
                            ),
                            SizedBox(height: 20),
                            Text(
                              _getString('loading'),
                              style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else ...[
                      // Enhanced Health Score Circle
                      Container(
                        margin: EdgeInsets.only(bottom: 30),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 220,
                              height: 220,
                              child: CircularProgressIndicator(
                                value: _healthScore / 100,
                                strokeWidth: 15,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(_healthColor),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    '$_healthScore',
                                    style: TextStyle(
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                      color: _healthColor,
                                    ),
                                  ),
                                  Text(
                                    _healthStatus,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Enhanced Status Card
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [_healthColor.withOpacity(0.1), Colors.white],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _healthColor.withOpacity(0.3), width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: _healthColor.withOpacity(0.1),
                              blurRadius: 10,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: _healthColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(Icons.health_and_safety, color: _healthColor, size: 28),
                            ),
                            SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _getString('healthStatus'),
                                    style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    _healthStatus,
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 30),

                      // Enhanced AI Health Tips Section
                      Container(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.shade600,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.psychology, color: Colors.white, size: 24),
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _getString('healthTipsTitle'),
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            SizedBox(height: 16),

                            ..._aiTips.asMap().entries.map((entry) {
                              final index = entry.key;
                              final tip = entry.value;

                              return Container(
                                margin: EdgeInsets.only(bottom: 12),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade600,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${index + 1}',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Container(
                                        padding: EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: Colors.blue.shade100),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(0.05),
                                              blurRadius: 5,
                                              offset: Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          tip,
                                          style: TextStyle(
                                            fontSize: 16,
                                            color: Colors.black87,
                                            height: 1.4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
                        ),
                      ),

                      SizedBox(height: 30),

                      // Enhanced Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                setState(() {
                                  _showResults = false;
                                  _currentPage = 0;
                                  _answers.clear();
                                  _inputAnswers.clear();
                                  _multipleAnswers.clear();
                                  _selectedConditions.clear();
                                  _hasUnsavedProgress = false;
                                });
                                _slideController.reset();
                                _pageController.animateToPage(0,
                                    duration: Duration(milliseconds: 300),
                                    curve: Curves.easeInOut);
                                _clearSavedProgress();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade600,
                                padding: EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 2,
                              ),
                              icon: Icon(Icons.refresh, color: Colors.white),
                              label: Text(
                                _getString('retakeSurvey'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 16),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                _showHealthHistoryDialog();
                              },
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                side: BorderSide(color: Colors.blue.shade600, width: 2),
                              ),
                              icon: Icon(Icons.trending_up, color: Colors.blue.shade600),
                              label: Text(
                                _getString('trackMore'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blue.shade600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    SizedBox(height: 30),
                  ],
                ),
              ),

              // Celebration Animation Overlay
              if (_celebrationController.isAnimating)
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _celebrationController,
                    builder: (context, child) {
                      return Container(
                        color: Colors.black.withOpacity(0.3 * _celebrationController.value),
                        child: Center(
                          child: ScaleTransition(
                            scale: Tween(begin: 0.0, end: 1.0).animate(
                                CurvedAnimation(parent: _celebrationController, curve: Curves.elasticOut)
                            ),
                            child: Container(
                              padding: EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 20,
                                    offset: Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.celebration, size: 64, color: Colors.green.shade600),
                                  SizedBox(height: 16),
                                  Text(
                                    _getString('healthImprovement'),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green.shade800,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  if (_previousHealthScore != null)
                                    Text(
                                      '+${_healthScore - _previousHealthScore!} points!',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green.shade600,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showHealthHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.history, color: Colors.blue.shade600),
            SizedBox(width: 8),
            Text(_getString('healthHistory')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.calendar_today, color: Colors.blue.shade600),
              ),
              title: Text(_getString('weeklyCheckup')),
              subtitle: Text(_getString('scheduleNextSurvey')),
              onTap: () {
                Navigator.pop(context);
                // Schedule weekly reminder
              },
            ),
            Divider(),
            ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.tips_and_updates, color: Colors.green.shade600),
              ),
              title: Text(_getString('dailyTips')),
              subtitle: Text(_getString('getDailyTips')),
              onTap: () {
                Navigator.pop(context);
                // Show daily tips screen
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getString('close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;

        if (_hasUnsavedProgress && !_showResults) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Save Progress?'),
              content: Text('You have unsaved progress. Do you want to save it?'),
              actions: [
                TextButton(
                  onPressed: () {
                    _clearSavedProgress();
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: Text('Discard'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  child: Text('Save & Exit'),
                ),
              ],
            ),
          );
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: Color(0xFFE0F7FA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              margin: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.arrow_back, color: Colors.blue.shade700, size: 20),
            ),
          ),
          title: Text(
            _getString('healthTitle'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade700,
            ),
          ),
          centerTitle: true,
          actions: [
            PopupMenuButton<String>(
              icon: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.language, color: Colors.blue.shade700, size: 20),
              ),
              onSelected: (language) {
                setState(() {
                  _selectedLanguage = language;
                  if (!_showResults) {
                    // Only reset if not showing results
                    if (_currentPage == 0) {
                      _answers.clear();
                      _inputAnswers.clear();
                      _multipleAnswers.clear();
                    }
                  }
                });
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'en',
                  child: Row(
                    children: [
                      Icon(Icons.flag, size: 16),
                      SizedBox(width: 8),
                      Text('English'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'hi',
                  child: Row(
                    children: [
                      Icon(Icons.flag, size: 16),
                      SizedBox(width: 8),
                      Text('हिंदी'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'pa',
                  child: Row(
                    children: [
                      Icon(Icons.flag, size: 16),
                      SizedBox(width: 8),
                      Text('ਪੰਜਾਬੀ'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: _showResults ? _buildResultsScreen() : _buildQuestionScreen(),
      ),
    );
  }
}