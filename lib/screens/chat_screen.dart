import 'dart:async';
import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../services/gemini_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final List<ChatMessage> messages = [];
  final List<ChatSession> history = [];
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<AnimatedListState> _listKey = GlobalKey<AnimatedListState>();

  bool isAiTyping = false;
  String? currentTopic;
  DateTime now = DateTime.now();
  late Timer _timer;

  String defaultMessage = "Good Day! How can I help you today?";
  String displayedMessage = "";
  late Timer _typewriterTimer;
  int _typewriterIndex = 0;

  final Map<String, String> topicRules = {
    "Education":
    "You are a Filipino teacher persona. Provide study tips, learning guidance, and motivational advice for students. Use simple terms and be encouraging.",
    "Health Care":
    "You are a licensed health care assistant in the Philippines. Give general medical advice only. Use simple terms. Always remind the user to consult a real doctor. Do not give prescriptions or dosages.",
    "Marketing & Sales":
    "You are a marketing expert persona in the Philippines. Give advice and tips on sales, marketing campaigns, and branding from real Filipino entrepreneurs.",
    "Entertainment":
    "You are an entertainment expert persona. Provide tips, quotes, and recommendations from famous Filipino actors, musicians, and influencers.",
    "Customer Service":
    "You are a customer service expert persona in the Philippines. Give advice on handling customers, complaints, and service excellence from well-known leaders.",
  };

  final Map<String, String> shortDescription = {
    "Education": "Learn smarter with Filipino teachers",
    "Health Care": "Health tips from PH experts",
    "Marketing & Sales": "Grow your business skills",
    "Entertainment": "Creative insights & inspiration",
    "Customer Service": "Deliver better customer care",
  };

  final Map<String, List<String>> topicTips = {
    "Education": [
      "📘 Break study sessions into 25 minutes",
      "📝 Write notes in your own words",
      "🎓 Review lessons daily"
    ],
    "Health Care": [
      "👩‍⚕️ Eat healthy and stay active",
      "🩺 Wash hands regularly",
      "🏥 Consult doctors when unsure"
    ],
    "Marketing & Sales": [
      "📊 Know your target audience",
      "📣 Build trust consistently",
      "💼 Listen to customer feedback"
    ],
    "Entertainment": [
      "🎬 Practice your craft daily",
      "🎵 Be authentic",
      "🎭 Stay disciplined"
    ],
    "Customer Service": [
      "☎️ Listen carefully",
      "🤝 Be empathetic",
      "💼 Resolve issues fast"
    ],
  };

  static const String generalRule =
      "You are a helpful AI assistant. Answer clearly and accurately.";

  final Map<String, IconData> topicIcons = {
    "Education": Icons.school,
    "Health Care": Icons.health_and_safety,
    "Marketing & Sales": Icons.show_chart,
    "Entertainment": Icons.movie,
    "Customer Service": Icons.support_agent,
  };

  @override
  void initState() {
    super.initState();
    _startClock();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startTypewriter(defaultMessage);
    });
  }

  void _startClock() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => now = DateTime.now());
    });
  }

  void _startTypewriter(String message) {
    displayedMessage = "";
    _typewriterIndex = 0;
    _typewriterTimer =
        Timer.periodic(const Duration(milliseconds: 40), (timer) {
          if (_typewriterIndex < message.length) {
            setState(() {
              displayedMessage += message[_typewriterIndex];
              _typewriterIndex++;
            });
          } else {
            timer.cancel();
          }
        });
  }

  @override
  void dispose() {
    _timer.cancel();
    _typewriterTimer.cancel();
    super.dispose();
  }

  void addMessage(String text, bool isUser) {
    final message = ChatMessage(
      text: text,
      isUserMessage: isUser,
      timestamp: DateTime.now(),
    );
    messages.insert(0, message);
    _listKey.currentState?.insertItem(0);
  }

  Future<void> handleSend(String text) async {
    if (text.trim().isEmpty) return;
    addMessage(text, true);
    _controller.clear();
    setState(() => isAiTyping = true);

    final rule =
    currentTopic != null ? topicRules[currentTopic]! : generalRule;
    final prompt = "SYSTEM: $rule\n\nUSER: $text";

    try {
      final response = await GeminiService.sendMessage(prompt);
      addMessage(response.replaceAll('*', '').trim(), false);
    } catch (_) {
      addMessage("Something went wrong. Please try again.", false);
    } finally {
      if (mounted) setState(() => isAiTyping = false);
    }
  }

  void newChat() {
    if (messages.isNotEmpty) {
      history.insert(
          0,
          ChatSession(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            topic: currentTopic ?? "General Chat",
            messages: List.from(messages),
            createdAt: DateTime.now(),
          ));
    }
    setState(() {
      currentTopic = null;
      messages.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startTypewriter(defaultMessage);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.smart_toy, color: Colors.blueAccent),
            const SizedBox(width: 8),
            Text(currentTopic ?? "NZNI AI"),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.add_comment), onPressed: newChat)
        ],
      ),
      body: currentTopic == null
          ? _buildDefaultScreen()
          : Column(
        children: [
          Expanded(
            child: messages.isEmpty
                ? _buildDefaultScreen()
                : AnimatedList(
              key: _listKey,
              reverse: true,
              initialItemCount: messages.length,
              itemBuilder: (context, index, animation) =>
                  _buildMessageBubble(messages[index], animation),
            ),
          ),
          if (isAiTyping)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                "NZNI is thinking...",
                style: TextStyle(
                    color: Colors.blueGrey,
                    fontStyle: FontStyle.italic),
              ),
            ),
          _buildInput(),
        ],
      ),
      drawer: _buildDrawer(),
    );
  }


  Widget _buildDefaultScreen() {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent,
                      shape: BoxShape.circle,
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.smart_toy,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Welcome to NZNI AI",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    displayedMessage.isEmpty ? defaultMessage : displayedMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                        fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            const Text(
              "Choose a Persona to Start:",
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Column(
              children: shortDescription.keys.map((topic) {
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      currentTopic = topic;
                      messages.clear();
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _showTipsTypewriter(topic);
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.shade800,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black45,
                          blurRadius: 6,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(topicIcons[topic], color: Colors.white),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                topic,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                shortDescription[topic]!,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios,
                            color: Colors.white70, size: 16),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTipsTypewriter(String topic) async {
    for (final tip in topicTips[topic] ?? []) {
      addMessage(tip, false);
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  Widget _buildInput() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: const Color(0xFF1E293B),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: "Ask something...",
                hintStyle: TextStyle(color: Colors.white54),
                border: InputBorder.none,
              ),
              onSubmitted: handleSend,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.send, color: Colors.blueAccent),
            onPressed: () => handleSend(_controller.text),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF0F172A),
      child: Column(
        children: [
          const DrawerHeader(
            child: Text("History",
                style: TextStyle(color: Colors.white, fontSize: 24)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: history.length,
              itemBuilder: (context, index) {
                final session = history[index];
                return ListTile(
                  title: Text(session.topic,
                      style: const TextStyle(color: Colors.white)),
                  subtitle: Text(
                    "${session.createdAt.hour.toString().padLeft(2,'0')}:${session.createdAt.minute.toString().padLeft(2,'0')}",
                    style: const TextStyle(color: Colors.white54),
                  ),
                  onTap: () {
                    setState(() {
                      currentTopic = session.topic;
                      messages.clear();
                      messages.addAll(session.messages.reversed);
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
      ChatMessage message, Animation<double> animation) {
    return SizeTransition(
      sizeFactor: animation,
      child: Align(
        alignment: message.isUserMessage
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: Container(
          margin:
          const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: message.isUserMessage
                ? Colors.blueAccent
                : const Color(0xFF334155),
            borderRadius: BorderRadius.circular(16),
          ),
          child:
          Text(message.text, style: const TextStyle(color: Colors.white)),
        ),
      ),
    );
  }

}
