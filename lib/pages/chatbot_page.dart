import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../app_theme_controller.dart';

// =====================================================
// JOURNAL ASSISTANT / CHATBOT PAGE
// =====================================================

class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<Map<String, dynamic>> _messages = [];

  bool _showSuggestions = true;
  bool _isTyping = false;
  bool _isSending = false;

  // =====================================================
  // GEMINI MODEL SETUP
  // =====================================================

  late final GenerativeModel _model;
  late ChatSession _chatSession;

  @override
  void initState() {
    super.initState();

    final apiKey = dotenv.env['GEMINI_API_KEY'];

    debugPrint('API KEY LOADED: ${apiKey != null && apiKey.isNotEmpty}');

    _model = GenerativeModel(
      model: 'gemini-3.5-flash',
      apiKey: apiKey ?? '',
      generationConfig: GenerationConfig(maxOutputTokens: 200),
      systemInstruction: Content.system(
        'You are a warm, supportive journal writing assistant. '
        'Help the user reflect, write journal entries, give writing prompts, '
        'and improve their writing. Keep responses concise and encouraging.',
      ),
    );

    // ChatSession maintains conversation history/context automatically.
    _chatSession = _model.startChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // =====================================================
  // SEND MESSAGE (REAL GEMINI CALL)
  // =====================================================

  Future<void> _sendMessage([String? suggestion]) async {
    if (_isSending) return;

    final message = (suggestion ?? _messageController.text).trim();

    if (message.isEmpty) return;

    _isSending = true;

    setState(() {
      _messages.add({'text': message, 'isUser': true});

      _messageController.clear();
      _showSuggestions = false;
      _isTyping = true;
    });

    _scrollToBottom();

    try {
      final response = await _chatSession
          .sendMessage(Content.text(message))
          .timeout(
            const Duration(seconds: 45),
            onTimeout: () => throw Exception('Request timed out. Try again.'),
          );

      final reply = response.text?.trim();

      if (!mounted) return;

      setState(() {
        _isTyping = false;

        _messages.add({
          'text': (reply == null || reply.isEmpty)
              ? "I couldn't generate a response. Please try again."
              : reply,
          'isUser': false,
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isTyping = false;

        _messages.add({
          'text':
              'Something went wrong while contacting the assistant.\n(${e.toString()})',
          'isUser': false,
        });
      });
    } finally {
      _isSending = false;
    }

    _scrollToBottom();
  }

  // =====================================================
  // SCROLL TO BOTTOM
  // =====================================================

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  // =====================================================
  // CLEAR CHAT
  // =====================================================

  void _clearChat() {
    if (_messages.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Clear conversation?',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          content: const Text('This will remove the current conversation.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: Text(
                'Cancel',
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _messages.clear();
                  _showSuggestions = true;
                  _isTyping = false;

                  // Reset chat session so Gemini forgets old context too.
                  _chatSession = _model.startChat();
                });

                Navigator.pop(context);
              },
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );
  }

  // =====================================================
  // BACK HANDLING (shared by AppBar back + system/browser back)
  // =====================================================

  void _handleBack() {
    if (_messages.isEmpty) {
      Navigator.pop(context);
    } else {
      setState(() {
        _messages.clear();
        _showSuggestions = true;
        _isTyping = false;

        // Reset chat session so Gemini forgets old context too.
        _chatSession = _model.startChat();
      });
    }
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark ? AppColors.borderDark : AppColors.border;

    final primaryColor = isDark ? AppColors.accent : AppColors.primary;

    return PopScope(
      canPop: _messages.isEmpty,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: backgroundColor,

        // =================================================
        // APP BAR
        // =================================================
        appBar: AppBar(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          elevation: 0,

          leading: IconButton(
            icon: const Icon(LucideIcons.arrowLeft, size: 22),
            onPressed: _handleBack,
          ),

          titleSpacing: 0,

          title: Row(
            children: [
              // AI ICON
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.sparkles,
                  color: Colors.white,
                  size: 19,
                ),
              ),

              const SizedBox(width: 11),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Journal Assistant',
                    style: TextStyle(
                      color: textColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Your writing companion',
                    style: TextStyle(
                      color: secondaryColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),

          actions: [
            IconButton(
              tooltip: 'Clear conversation',
              onPressed: _messages.isEmpty ? null : _clearChat,
              icon: Icon(
                LucideIcons.trash2,
                size: 20,
                color: _messages.isEmpty
                    ? secondaryColor.withOpacity(0.35)
                    : secondaryColor,
              ),
            ),

            const SizedBox(width: 5),
          ],
        ),

        // =================================================
        // BODY
        // =================================================
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: _messages.isEmpty
                    ? _buildWelcomeSection(
                        textColor,
                        secondaryColor,
                        cardColor,
                        borderColor,
                        primaryColor,
                      )
                    : _buildChatMessages(
                        textColor,
                        secondaryColor,
                        primaryColor,
                      ),
              ),

              // =================================================
              // INPUT AREA
              // =================================================
              _buildInputArea(
                cardColor,
                borderColor,
                textColor,
                secondaryColor,
                primaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // WELCOME SECTION
  // =====================================================

  Widget _buildWelcomeSection(
    Color textColor,
    Color secondaryColor,
    Color cardColor,
    Color borderColor,
    Color primaryColor,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
      child: Column(
        children: [
          const SizedBox(height: 15),

          // =================================================
          // LARGE AI ICON
          // =================================================
          Container(
            height: 76,
            width: 76,
            decoration: BoxDecoration(
              color: primaryColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.18),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              LucideIcons.sparkles,
              color: Colors.white,
              size: 34,
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'Hello, Writer ✦',
            style: TextStyle(
              color: textColor,
              fontSize: 25,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'I\u2019m your Journal Assistant.\n'
            'How can I help you today?',
            textAlign: TextAlign.center,
            style: TextStyle(color: secondaryColor, fontSize: 14, height: 1.5),
          ),

          const SizedBox(height: 30),

          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Try asking',
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

          const SizedBox(height: 12),

          // =================================================
          // SUGGESTIONS
          // =================================================
          _buildSuggestionCard(
            icon: LucideIcons.penLine,
            title: 'Help me start writing',
            subtitle: 'I don\u2019t know how to begin my journal.',
            cardColor: cardColor,
            borderColor: borderColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            primaryColor: primaryColor,
          ),

          const SizedBox(height: 10),

          _buildSuggestionCard(
            icon: LucideIcons.lightbulb,
            title: 'Give me a journal prompt',
            subtitle: 'Give me something interesting to write about.',
            cardColor: cardColor,
            borderColor: borderColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            primaryColor: primaryColor,
          ),

          const SizedBox(height: 10),

          _buildSuggestionCard(
            icon: LucideIcons.sparkles,
            title: 'Improve my writing',
            subtitle: 'Help me make my writing clearer and better.',
            cardColor: cardColor,
            borderColor: borderColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            primaryColor: primaryColor,
          ),

          const SizedBox(height: 10),

          _buildSuggestionCard(
            icon: LucideIcons.fileText,
            title: 'Summarize my journal',
            subtitle: 'Turn my journal entry into a short summary.',
            cardColor: cardColor,
            borderColor: borderColor,
            textColor: textColor,
            secondaryColor: secondaryColor,
            primaryColor: primaryColor,
          ),

          const SizedBox(height: 15),
        ],
      ),
    );
  }

  // =====================================================
  // SUGGESTION CARD
  // =====================================================

  Widget _buildSuggestionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryColor,
    required Color primaryColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          _sendMessage(title);
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: primaryColor, size: 20),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      subtitle,
                      style: TextStyle(
                        color: secondaryColor,
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(LucideIcons.chevronRight, size: 18, color: secondaryColor),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // CHAT MESSAGES
  // =====================================================

  Widget _buildChatMessages(
    Color textColor,
    Color secondaryColor,
    Color primaryColor,
  ) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      itemCount: _messages.length + (_isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (_isTyping && index == _messages.length) {
          return _buildTypingIndicator(secondaryColor, primaryColor);
        }

        final message = _messages[index];

        return _buildMessageBubble(
          text: message['text'],
          isUser: message['isUser'],
          textColor: textColor,
          secondaryColor: secondaryColor,
          primaryColor: primaryColor,
        );
      },
    );
  }

  // =====================================================
  // MESSAGE BUBBLE
  // =====================================================

  Widget _buildMessageBubble({
    required String text,
    required bool isUser,
    required Color textColor,
    required Color secondaryColor,
    required Color primaryColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(
                color: primaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.sparkles,
                color: Colors.white,
                size: 17,
              ),
            ),
            const SizedBox(width: 9),
          ],

          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 310),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: isUser
                    ? primaryColor
                    : (Theme.of(context).brightness == Brightness.dark
                          ? AppColors.inputBackgroundDark
                          : AppColors.inputBackground),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(17),
                  topRight: const Radius.circular(17),
                  bottomLeft: Radius.circular(isUser ? 17 : 5),
                  bottomRight: Radius.circular(isUser ? 5 : 17),
                ),
                border: isUser
                    ? null
                    : Border.all(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.borderDark
                            : AppColors.border,
                      ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: isUser ? Colors.white : textColor,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // TYPING INDICATOR
  // =====================================================

  Widget _buildTypingIndicator(Color secondaryColor, Color primaryColor) {
    return Row(
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: primaryColor,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            LucideIcons.sparkles,
            color: Colors.white,
            size: 17,
          ),
        ),

        const SizedBox(width: 9),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.inputBackgroundDark
                : AppColors.inputBackground,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.borderDark
                  : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _dot(primaryColor),
              const SizedBox(width: 4),
              _dot(primaryColor),
              const SizedBox(width: 4),
              _dot(primaryColor),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dot(Color color) {
    return Container(
      height: 5,
      width: 5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  // =====================================================
  // INPUT AREA
  // =====================================================

  Widget _buildInputArea(
    Color cardColor,
    Color borderColor,
    Color textColor,
    Color secondaryColor,
    Color primaryColor,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, maxHeight: 120),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderColor),
              ),
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                style: TextStyle(color: textColor, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Ask Journal Assistant...',
                  hintStyle: TextStyle(color: secondaryColor, fontSize: 13),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                ),
                onSubmitted: (_) {
                  _sendMessage();
                },
              ),
            ),
          ),

          const SizedBox(width: 8),

          // SEND BUTTON
          Material(
            color: primaryColor,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () {
                _sendMessage();
              },
              child: const SizedBox(
                height: 48,
                width: 48,
                child: Icon(LucideIcons.arrowUp, color: Colors.white, size: 21),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
