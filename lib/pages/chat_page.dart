
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/message_model.dart';
import '../services/chat_service.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/message_input.dart';

class ChatPage extends StatefulWidget {
  final String otherUserId;
  final String otherUserName;
  final String? otherUserImage;

  const ChatPage({
    super.key,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserImage,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final ChatService _chatService = ChatService();

  final ScrollController _scrollController =
      ScrollController();

  @override
  void initState() {
    super.initState();

    _markMessagesAsRead();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markMessagesAsRead() async {
    try {
      await _chatService.markMessageAsRead(
        widget.otherUserId,
      );
    } catch (e) {
      debugPrint(
        'Error marking messages as read: $e',
      );
    }
  }

  Future<void> _sendMessage(String text) async {
    try {
      await _chatService.sendMessage(
        receiverId: widget.otherUserId,
        text: text,
      );

      await Future.delayed(
        const Duration(milliseconds: 100),
      );

      _scrollToBottom();
    } catch (e) {
      debugPrint(
        'SEND MESSAGE ERROR: $e',
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to send message.\n$e',
          ),
        ),
      );
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) {
      return;
    }

    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final messageDate = DateTime(
      dateTime.year,
      dateTime.month,
      dateTime.day,
    );

    final difference =
        today.difference(messageDate).inDays;

    if (difference == 0) {
      return 'Today';
    }

    if (difference == 1) {
      return 'Yesterday';
    }

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark =
        theme.brightness == Brightness.dark;

    final backgroundColor = isDark
        ? const Color(0xFF201C1A)
        : const Color(0xFFF7F3ED);

    final appBarColor = isDark
        ? const Color(0xFF302A27)
        : Colors.white;

    final primaryText = isDark
        ? Colors.white
        : const Color(0xFF302A27);

    final secondaryText = isDark
        ? Colors.white60
        : const Color(0xFF817872);

    return Scaffold(
      backgroundColor: backgroundColor,

      // --------------------------------------------------------
      // APP BAR
      // --------------------------------------------------------

      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: appBarColor,
        surfaceTintColor: Colors.transparent,

        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: primaryText,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        titleSpacing: 0,

        title: Row(
          children: [
            _buildProfileAvatar(
              isDark: isDark,
            ),

            const SizedBox(width: 11),

            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.otherUserName,
                    maxLines: 1,
                    overflow:
                        TextOverflow.ellipsis,
                    style: TextStyle(
                      color: primaryText,
                      fontSize: 16,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    'Message',
                    style: TextStyle(
                      color: secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      // --------------------------------------------------------
      // CHAT BODY
      // --------------------------------------------------------

      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<
                List<MessageModel>>(
              stream: _chatService.getMessages(
                widget.otherUserId,
              ),

              builder: (
                context,
                snapshot,
              ) {
                // ------------------------------------------------
                // DEBUG INFORMATION
                // ------------------------------------------------

                debugPrint(
                  'CHAT CONNECTION: '
                  '${snapshot.connectionState}',
                );

                debugPrint(
                  'CHAT HAS DATA: '
                  '${snapshot.hasData}',
                );

                debugPrint(
                  'CHAT HAS ERROR: '
                  '${snapshot.hasError}',
                );

                debugPrint(
                  'CHAT ERROR: '
                  '${snapshot.error}',
                );

                // ------------------------------------------------
                // ERROR
                // ------------------------------------------------

                if (snapshot.hasError) {
                  final errorText =
                      snapshot.error?.toString() ??
                          'Unknown error';

                  debugPrint(
                    '==============================',
                  );

                  debugPrint(
                    'CHAT FIRESTORE ERROR',
                  );

                  debugPrint(errorText);

                  debugPrint(
                    '==============================',
                  );

                  return Center(
                    child:
                        SingleChildScrollView(
                      padding:
                          const EdgeInsets.all(
                        24,
                      ),
                      child: Column(
                        mainAxisAlignment:
                            MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons
                                .error_outline_rounded,
                            size: 48,
                            color:
                                Colors.red.shade400,
                          ),

                          const SizedBox(
                            height: 16,
                          ),

                          Text(
                            'Unable to load messages',
                            textAlign:
                                TextAlign.center,
                            style: TextStyle(
                              color: primaryText,
                              fontSize: 17,
                              fontWeight:
                                  FontWeight.w600,
                            ),
                          ),

                          const SizedBox(
                            height: 12,
                          ),

                          SelectableText(
                            errorText,
                            textAlign:
                                TextAlign.center,
                            style: TextStyle(
                              color:
                                  secondaryText,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(
                            height: 20,
                          ),

                          Text(
                            'Please check the error above.',
                            textAlign:
                                TextAlign.center,
                            style: TextStyle(
                              color:
                                  secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // ------------------------------------------------
                // LOADING
                // ------------------------------------------------

                if (snapshot.connectionState ==
                        ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return Center(
                    child:
                        CircularProgressIndicator(
                      color: isDark
                          ? const Color(
                              0xFFB79B84,
                            )
                          : const Color(
                              0xFF66534A,
                            ),
                    ),
                  );
                }

                // ------------------------------------------------
                // GET MESSAGES
                // ------------------------------------------------

                final messages =
                    snapshot.data ?? [];

                // ------------------------------------------------
                // EMPTY CHAT
                // ------------------------------------------------

                if (messages.isEmpty) {
                  return _buildEmptyChat(
                    primaryText,
                    secondaryText,
                  );
                }

                // ------------------------------------------------
                // MARK INCOMING MESSAGES AS READ
                // ------------------------------------------------

                WidgetsBinding.instance
                    .addPostFrameCallback(
                  (_) {
                    _markMessagesAsRead();
                  },
                );

                // ------------------------------------------------
                // MESSAGE LIST
                // ------------------------------------------------

                return ListView.builder(
                  controller:
                      _scrollController,

                  padding:
                      const EdgeInsets.fromLTRB(
                    8,
                    16,
                    8,
                    12,
                  ),

                  itemCount:
                      messages.length,

                  itemBuilder:
                      (context, index) {
                    final message =
                        messages[index];

                    final isMe =
                        message.senderId ==
                            _chatService
                                .currentUserId;

                    final showDate =
                        index == 0 ||
                        _formatDate(
                              messages[
                                  index - 1]
                                  .createdAt,
                            ) !=
                            _formatDate(
                              message.createdAt,
                            );

                    return Column(
                      children: [
                        if (showDate)
                          _buildDateLabel(
                            _formatDate(
                              message.createdAt,
                            ),
                            secondaryText,
                          ),

                        ChatBubble(
                          message: message,
                          isMe: isMe,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // ------------------------------------------------------
          // MESSAGE INPUT
          // ------------------------------------------------------

          MessageInput(
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // PROFILE AVATAR
  // ------------------------------------------------------------

  Widget _buildProfileAvatar({
    required bool isDark,
  }) {
    final backgroundColor = isDark
        ? const Color(0xFF514139)
        : const Color(0xFFE8DED3);

    final iconColor = isDark
        ? const Color(0xFFE8DED3)
        : const Color(0xFF66534A);

    if (widget.otherUserImage != null &&
        widget.otherUserImage!
            .trim()
            .isNotEmpty) {
      return CircleAvatar(
        radius: 21,
        backgroundImage:
            NetworkImage(
          widget.otherUserImage!,
        ),
      );
    }

    return CircleAvatar(
      radius: 21,
      backgroundColor:
          backgroundColor,
      child: Icon(
        Icons.person_outline_rounded,
        color: iconColor,
        size: 22,
      ),
    );
  }

  // ------------------------------------------------------------
  // EMPTY CHAT
  // ------------------------------------------------------------

  Widget _buildEmptyChat(
    Color primaryText,
    Color secondaryText,
  ) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration:
                  const BoxDecoration(
                color: Color(0xFFE8DED3),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons
                    .chat_bubble_outline_rounded,
                size: 32,
                color:
                    Color(0xFF66534A),
              ),
            ),

            const SizedBox(height: 16),

            Text(
              'Start a conversation',
              style: TextStyle(
                color: primaryText,
                fontSize: 17,
                fontWeight:
                    FontWeight.w600,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              'Send a message to '
              '${widget.otherUserName}.',
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                color: secondaryText,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // DATE LABEL
  // ------------------------------------------------------------

  Widget _buildDateLabel(
    String date,
    Color textColor,
  ) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(
        vertical: 10,
      ),
      child: Container(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
        decoration:
            BoxDecoration(
          color:
              Colors.black.withOpacity(
            0.05,
          ),
          borderRadius:
              BorderRadius.circular(20),
        ),
        child: Text(
          date,
          style: TextStyle(
            color: textColor,
            fontSize: 10,
            fontWeight:
                FontWeight.w500,
          ),
        ),
      ),
    );
  }
}