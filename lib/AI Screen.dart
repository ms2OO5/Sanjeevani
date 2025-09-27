import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MitraAIScreen extends StatefulWidget {
  @override
  State<MitraAIScreen> createState() => _MitraAIScreenState();
}

class _MitraAIScreenState extends State<MitraAIScreen> with TickerProviderStateMixin {
  final _controller = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];

  bool _isTyping = false;
  bool _showVoicePopup = false;
  bool _showDoctorOptions = false;
  String _userName = "User";
  bool _isBotReplying = false;
  String? _currentBotReply;
  String _selectedSpecialty = "General Medicine";
  String _currentModelEndpoint = "general";

  Timer? _voicePopupTimer;
  late final AnimationController _pulseController;

  // Specialty-based suggestions with multilingual support
  Map<String, Map<String, List<String>>> _specialtySuggestions = {
    'Pediatrics': {
      'en': [
        "Child vaccination schedule",
        "Common cold in children",
        "Baby feeding guidelines",
        "Growth milestones",
        "Childhood allergies"
      ],
      'hi': [
        "बच्चों का टीकाकरण कार्यक्रम",
        "बच्चों में सामान्य सर्दी",
        "बच्चे के भोजन की दिशा",
        "विकास के महत्वपूर्ण चरण",
        "बचपन की एलर्जी"
      ],
      'pa': [
        "ਬੱਚਿਆਂ ਦਾ ਟੀਕਾਕਰਣ ਪ੍ਰੋਗਰਾਮ",
        "ਬੱਚਿਆਂ ਵਿੱਚ ਆਮ ਜ਼ੁਕਾਮ",
        "ਬੱਚੇ ਦੇ ਭੋਜਨ ਦੇ ਨਿਯਮ",
        "ਵਿਕਾਸ ਦੇ ਪੜਾਅ",
        "ਬਚਪਨ ਦੀ ਐਲਰਜੀ"
      ]
    },
    'Geriatrics': {
      'en': [
        "Blood pressure management",
        "Diabetes in elderly",
        "Joint pain solutions",
        "Memory care tips",
        "Heart health for seniors"
      ],
      'hi': [
        "रक्तचाप प्रबंधन",
        "बुजुर्गों में मधुमेह",
        "जोड़ों के दर्द का इलाज",
        "याददाश्त की देखभाल",
        "बुजुर्गों के लिए हृदय स्वास्थ्य"
      ],
      'pa': [
        "ਬਲੱਡ ਪ੍ਰੈਸ਼ਰ ਦਾ ਪ੍ਰਬੰਧਨ",
        "ਬੁਜ਼ੁਰਗਾਂ ਵਿੱਚ ਸ਼ੂਗਰ",
        "ਜੋੜਾਂ ਦੇ ਦਰਦ ਦਾ ਹੱਲ",
        "ਯਾਦਦਾਸ਼ਤ ਦੀ ਦੇਖਭਾਲ",
        "ਬੁਜ਼ੁਰਗਾਂ ਲਈ ਦਿਲ ਦੀ ਸਿਹਤ"
      ]
    },
    'Homeopathy': {
      'en': [
        "Natural remedies for headache",
        "Herbal treatments for anxiety",
        "Homeopathic cold medicine",
        "Natural digestive aids",
        "Holistic stress management"
      ],
      'hi': [
        "सिरदर्द के लिए प्राकृतिक उपचार",
        "चिंता के लिए जड़ी-बूटी उपचार",
        "होम्योपैथिक सर्दी की दवा",
        "प्राकृतिक पाचन सहायक",
        "समग्र तनाव प्रबंधन"
      ],
      'pa': [
        "ਸਿਰ ਦਰਦ ਲਈ ਕੁਦਰਤੀ ਇਲਾਜ",
        "ਚਿੰਤਾ ਲਈ ਜੜੀ-ਬੂਟੀਆਂ ਦਾ ਇਲਾਜ",
        "ਹੋਮੀਓਪੈਥਿਕ ਸਰਦੀ ਦੀ ਦਵਾਈ",
        "ਕੁਦਰਤੀ ਪਾਚਨ ਸਹਾਇਕ",
        "ਸੰਪੂਰਨ ਤਣਾਅ ਪ੍ਰਬੰਧਨ"
      ]
    },
    'Sexual Health': {
      'en': [
        "Safe sex practices",
        "Reproductive health basics",
        "STD prevention methods",
        "Family planning advice",
        "Sexual wellness tips"
      ],
      'hi': [
        "सुरक्षित यौन संबंध",
        "प्रजनन स्वास्थ्य मूल बातें",
        "यौन संचारित रोग रोकथाम",
        "परिवार नियोजन सलाह",
        "यौन कल्याण सुझाव"
      ],
      'pa': [
        "ਸੁਰੱਖਿਅਤ ਯੌਨ ਸੰਬੰਧ",
        "ਪ੍ਰਜਨਨ ਸਿਹਤ ਮੂਲ ਗੱਲਾਂ",
        "ਯੌਨ ਰੋਗਾਂ ਦੀ ਰੋਕਥਾਮ",
        "ਪਰਿਵਾਰ ਨਿਯੋਜਨ ਸਲਾਹ",
        "ਯੌਨ ਕਲਿਆਣ ਸੁਝਾਅ"
      ]
    },
    'General Medicine': {
      'en': [
        "Common flu symptoms",
        "Healthy diet tips",
        "Exercise recommendations",
        "Sleep hygiene advice",
        "Stress management techniques"
      ],
      'hi': [
        "सामान्य फ्लू के लक्षण",
        "स्वस्थ आहार सुझाव",
        "व्यायाम की सिफारिशें",
        "नींद की स्वच्छता सलाह",
        "तनाव प्रबंधन तकनीकें"
      ],
      'pa': [
        "ਆਮ ਫਲੂ ਦੇ ਲੱਛਣ",
        "ਸਿਹਤਮੰਦ ਖੁਰਾਕ ਸੁਝਾਅ",
        "ਕਸਰਤ ਦੀਆਂ ਸਿਫਾਰਸ਼ਾਂ",
        "ਨੀਂਦ ਦੀ ਸਫਾਈ ਸਲਾਹ",
        "ਤਣਾਅ ਪ੍ਰਬੰਧਨ ਤਕਨੀਕਾਂ"
      ]
    }
  };

  // ML Model endpoints for different specialties
  Map<String, String> _modelEndpoints = {
    'Pediatrics': 'pediatric',
    'Geriatrics': 'geriatric',
    'Homeopathy': 'homeopathy',
    'Sexual Health': 'sexual_health',
    'General Medicine': 'general'
  };

  final List<Map<String, dynamic>> _doctorSpecialties = [
    {
      'name': 'Dr for Children',
      'subtitle': 'Pediatric Care & Child Health',
      'icon': Icons.child_care,
      'color': Colors.pink,
      'specialty': 'Pediatrics'
    },
    {
      'name': 'Dr for Old Ages',
      'subtitle': 'Geriatric Care & Senior Health',
      'icon': Icons.elderly,
      'color': Colors.orange,
      'specialty': 'Geriatrics'
    },
    {
      'name': 'Dr of Homeopathy',
      'subtitle': 'Natural & Holistic Medicine',
      'icon': Icons.local_florist,
      'color': Colors.green,
      'specialty': 'Homeopathy'
    },
    {
      'name': 'Dr about Sex Education',
      'subtitle': 'Sexual Health & Education',
      'icon': Icons.favorite,
      'color': Colors.red,
      'specialty': 'Sexual Health'
    },
    {
      'name': 'General Medicine',
      'subtitle': 'General Health & Wellness',
      'icon': Icons.local_hospital,
      'color': Colors.blue,
      'specialty': 'General Medicine'
    },
  ];

  // Localization strings fallback
  Map<String, String> _localizedStrings = {
    'hello': 'Hello',
    'drAiIntro': "I'm Dr. AI specialized in",
    'howCanIHelp': 'How can I help you today?',
    'chooseDoctorSpecialty': 'Choose Your Doctor Specialty',
    'specialtySwitch': "Great! I've switched to",
    'specialtyMode': 'mode. I\'m now specialized in this field.',
    'howCanIAssist': 'How can I assist you?',
    'askDrAi': 'Ask Dr. AI about',
    'drAi': 'Dr. AI',
    'drAiTyping': 'Dr. AI is typing...',
    'listening': 'Listening...',
    'errorResponse': 'Sorry, something went wrong',
    'technicalDifficulties': 'I\'m experiencing some technical difficulties. Please try again in a moment.',
    'reportSubmitted': 'Report submitted successfully!',
    'refreshChat': 'Refresh Chat',
    'reportProblem': 'Report Problem',
  };

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    _voicePopupTimer?.cancel();
    super.dispose();
  }

  // FIXED: Safe language code retrieval
  String _getCurrentLanguage() {
    try {
      final locale = Localizations.localeOf(context);
      return locale.languageCode;
    } catch (e) {
      print("Error getting locale: $e");
      return 'en'; // Fallback to English
    }
  }

  String _getLocalizedString(String key) {
    // This is a fallback method when AppLocalizations is not available
    return _localizedStrings[key] ?? key;
  }

  List<String> _getCurrentSuggestions() {
    final locale = _getCurrentLanguage();
    final suggestions = _specialtySuggestions[_selectedSpecialty];
    if (suggestions != null && suggestions.containsKey(locale)) {
      return suggestions[locale]!;
    }
    // Fallback to English if locale not found
    return _specialtySuggestions[_selectedSpecialty]?['en'] ?? [];
  }

  Future<void> _fetchUserName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        setState(() => _userName = "User");
        _initializeChat();
        return;
      }

      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final name = doc.data()?['name'];
      if (name != null && mounted) {
        setState(() => _userName = name);
      }
    } catch (e) {
      print("Error fetching user name: $e");
      setState(() => _userName = "User");
    }
    _initializeChat();
  }

  void _initializeChat() {
    if (mounted) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (mounted) {
          _addBotMessage("${_getLocalizedString('hello')} $_userName! ${_getLocalizedString('drAiIntro')} $_selectedSpecialty. ${_getLocalizedString('howCanIHelp')}");
        }
      });
    }
  }

  void _selectSpecialty(String specialty) {
    setState(() {
      _selectedSpecialty = specialty;
      _currentModelEndpoint = _modelEndpoints[specialty] ?? 'general';
      _showDoctorOptions = false;
      _messages.clear();
    });

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _addBotMessage("${_getLocalizedString('specialtySwitch')} $specialty ${_getLocalizedString('specialtyMode')} ${_getLocalizedString('howCanIAssist')}");
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _addUserMessage(text);
    _controller.clear();
    setState(() {
      _isTyping = true;
      _isBotReplying = true;
    });

    try {
      // Enhanced API call with ML model switching
      final response = await http.post(
        Uri.parse("http://10.0.2.2:8000/chat"),
        headers: {
          "Content-Type": "application/json",
          "Accept-Language": _getCurrentLanguage(),
        },
        body: jsonEncode({
          "message": text,
          "specialty": _selectedSpecialty,
          "language": _getCurrentLanguage(),
          "user_id": FirebaseAuth.instance.currentUser?.uid ?? "anonymous",
          "context": "You are a doctor specialized in $_selectedSpecialty. Answer medical questions professionally and safely in ${_getCurrentLanguage()} language.",
          "model_type": _currentModelEndpoint
        }),
      );

      final data = jsonDecode(response.body);
      final reply = data['reply'] ?? _getLocalizedString('errorResponse');
      _currentBotReply = reply;
      await _addBotMessage(reply);

      // Store conversation for ML model training (optional)
      _storeConversation(text, reply);

    } catch (e) {
      print("API Error: $e");
      await _addBotMessage(_getLocalizedString('technicalDifficulties'));
    } finally {
      if (mounted) {
        setState(() {
          _isTyping = false;
          _isBotReplying = false;
          _currentBotReply = null;
        });
      }
    }
  }

  // Store conversation for ML model improvement
  Future<void> _storeConversation(String userMessage, String botReply) async {
    try {
      await FirebaseFirestore.instance.collection('ai_conversations').add({
        'user_id': FirebaseAuth.instance.currentUser?.uid ?? "anonymous",
        'specialty': _selectedSpecialty,
        'model_endpoint': _currentModelEndpoint,
        'user_message': userMessage,
        'bot_reply': botReply,
        'language': _getCurrentLanguage(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print("Error storing conversation: $e");
    }
  }

  void _stopBotReply() {
    if (_isBotReplying && _currentBotReply != null) {
      setState(() {
        if (_messages.isNotEmpty && _messages.last['animated'] == true) {
          _messages.removeLast();
        }
        _messages.add({"text": _currentBotReply!, "isUser": false});
        _isBotReplying = false;
        _currentBotReply = null;
        _isTyping = false;
      });
    }
  }

  void _addUserMessage(String text) async {
    await _animateMessage(text, isUser: true);
  }

  Future<void> _addBotMessage(String text) async {
    if (!mounted) return;

    _isBotReplying = true;
    _currentBotReply = text;
    for (int i = 1; i <= text.length; i++) {
      if (!_isBotReplying || !mounted) return;
      final partial = text.substring(0, i);
      setState(() {
        if (_messages.isNotEmpty && _messages.last['animated'] == true) {
          _messages.removeLast();
        }
        _messages.add({"text": partial, "isUser": false, "animated": true});
      });
      await Future.delayed(const Duration(milliseconds: 30));
    }
    if (mounted) {
      setState(() {
        if (_messages.isNotEmpty && _messages.last['animated'] == true) {
          _messages.removeLast();
        }
        _messages.add({"text": text, "isUser": false});
        _isBotReplying = false;
        _currentBotReply = null;
      });
    }
  }

  Future<void> _animateMessage(String text, {required bool isUser}) async {
    if (!mounted) return;

    for (int i = 1; i <= text.length; i++) {
      if (!mounted) return;
      final partial = text.substring(0, i);
      setState(() {
        if (_messages.isNotEmpty && _messages.last['animated'] == true) {
          _messages.removeLast();
        }
        _messages.add({"text": partial, "isUser": isUser, "animated": true});
      });
      await Future.delayed(Duration(milliseconds: isUser ? 10 : 30));
    }
    if (mounted) {
      setState(() {
        if (_messages.isNotEmpty && _messages.last['animated'] == true) {
          _messages.removeLast();
        }
        _messages.add({"text": text, "isUser": isUser});
      });
    }
  }

  void _refreshChat() {
    setState(() => _messages.clear());
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _addBotMessage("${_getLocalizedString('hello')} $_userName! ${_getLocalizedString('drAiIntro')} $_selectedSpecialty. ${_getLocalizedString('howCanIHelp')}");
      }
    });
  }

  Widget _buildDoctorOptionsModal() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getLocalizedString('chooseDoctorSpecialty'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _showDoctorOptions = false),
                  icon: Icon(Icons.close, color: Colors.blue.shade800),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _doctorSpecialties.length,
              itemBuilder: (context, index) {
                final specialty = _doctorSpecialties[index];
                final isSelected = _selectedSpecialty == specialty['specialty'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isSelected ? specialty['color'].withOpacity(0.1) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? specialty['color'] : Colors.grey.shade300,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: specialty['color'].withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        specialty['icon'],
                        color: specialty['color'],
                        size: 24,
                      ),
                    ),
                    title: Text(
                      specialty['name'],
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? specialty['color'] : Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      specialty['subtitle'],
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    trailing: isSelected
                        ? Icon(Icons.check_circle, color: specialty['color'])
                        : Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                    onTap: () => _selectSpecialty(specialty['specialty']),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isUser = message['isUser'];
    final text = message['text'] ?? "";

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue.shade600 : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: const Offset(2, 2),
            )
          ],
        ),
        child: Text(
          text,
          style: TextStyle(
            color: isUser ? Colors.white : Colors.black87,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget _buildVoicePopup() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: Tween(begin: 1.0, end: 1.2).animate(CurvedAnimation(
                parent: _pulseController,
                curve: Curves.easeInOut,
              )),
              child: const Icon(Icons.mic_none, size: 60, color: Colors.purpleAccent),
            ),
            const SizedBox(height: 10),
            Text(_getLocalizedString('listening'), style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    final suggestions = _getCurrentSuggestions();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final suggestion = suggestions[index];
          return ActionChip(
            backgroundColor: Colors.blue.shade50,
            label: Text(
              suggestion,
              style: TextStyle(fontSize: 14, color: Colors.blue.shade700),
              overflow: TextOverflow.ellipsis,
            ),
            onPressed: () {
              _controller.text = suggestion;
              _sendMessage();
            },
          );
        },
      ),
    );
  }

  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2))],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => _showDoctorOptions = true),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.medical_services,
                color: Colors.blue.shade600,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  hintText: "${_getLocalizedString('askDrAi')} $_selectedSpecialty...",
                  hintStyle: TextStyle(color: Colors.grey.shade600),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendMessage(),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _isBotReplying
              ? GestureDetector(
            onTap: _stopBotReply,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.stop, color: Colors.red.shade600, size: 20),
            ),
          )
              : (_controller.text.trim().isNotEmpty
              ? GestureDetector(
            onTap: _sendMessage,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.blue.shade600,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.send, color: Colors.white, size: 20),
            ),
          )
              : const SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.only(top: 40, left: 16, right: 16, bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade600, Colors.blue.shade700],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.medical_services, color: Colors.blue.shade600, size: 24),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_getLocalizedString('drAi'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  Text(_selectedSpecialty, style: TextStyle(fontSize: 12, color: Colors.white70)),
                ],
              ),
            ],
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (value) {
              if (value == 'refresh') _refreshChat();
              if (value == 'report') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(_getLocalizedString('reportSubmitted'))),
                );
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'refresh', child: Text(_getLocalizedString('refreshChat'))),
              PopupMenuItem(value: 'report', child: Text(_getLocalizedString('reportProblem'))),
            ],
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade50, Colors.white],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: _messages.length + (_isTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isTyping && index == _messages.length) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Icon(Icons.medical_services, color: Colors.blue.shade600, size: 16),
                            ),
                            const SizedBox(width: 8),
                            Text(_getLocalizedString('drAiTyping'), style: TextStyle(color: Colors.grey.shade600, fontStyle: FontStyle.italic)),
                          ],
                        ),
                      );
                    }
                    return _buildMessageBubble(_messages[index]);
                  },
                ),
              ),
              _buildSuggestions(),
              const Divider(height: 1),
              _buildInputArea(),
            ],
          ),
          if (_showVoicePopup) _buildVoicePopup(),
          if (_showDoctorOptions)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showDoctorOptions = false),
                child: Container(
                  color: Colors.black.withOpacity(0.5),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: _buildDoctorOptionsModal(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
