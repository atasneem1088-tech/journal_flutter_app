
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'new_chat_page.dart';
import 'chat_page.dart';
import '../services/chat_service.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final ChatService _chatService = ChatService();
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> _deleteConversation(
    String conversationId,
  ) async {
    try {
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .delete();
    } catch (e) {
      debugPrint(
        'Error deleting conversation: $e',
      );
    }
  }

  // Get the other user's information
  Future<Map<String, dynamic>> _getUserInfo(
    String userId,
  ) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      if (doc.exists && doc.data() != null) {
        return doc.data()!;
      }
    } catch (e) {
      debugPrint(
        'Error loading user info: $e',
      );
    }

    return {};
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    final backgroundColor = isDark
        ? const Color(0xFF201C1A)
        : const Color(0xFFF7F3ED);

    final cardColor = isDark
        ? const Color(0xFF302A27)
        : Colors.white;

    final primaryText = isDark
        ? Colors.white
        : const Color(0xFF302A27);

    final secondaryText = isDark
        ? Colors.white60
        : const Color(0xFF817872);

    final iconBackground = isDark
        ? const Color(0xFF514139)
        : const Color(0xFFE8DED3);

    final iconColor = isDark
        ? const Color(0xFFE8DED3)
        : const Color(0xFF66534A);

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor:
            Colors.transparent,
        title: Text(
          'Messages',
          style: TextStyle(
            color: primaryText,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const NewChatPage(),
                ),
              );
            },
            icon: Icon(
              Icons.edit_outlined,
              color: primaryText,
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream:
            _chatService.getConversations(),
        builder: (
          context,
          snapshot,
        ) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding:
                    const EdgeInsets.all(24),
                child: Text(
                  'Unable to load messages.',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    color: secondaryText,
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child:
                  CircularProgressIndicator(
                color: isDark
                    ? const Color(0xFFB79B84)
                    : const Color(0xFF66534A),
              ),
            );
          }

          final conversations =
              snapshot.data?.docs ?? [];

          if (conversations.isEmpty) {
            return _buildEmptyState(
              primaryText,
              secondaryText,
              iconBackground,
              iconColor,
            );
          }

          return ListView.separated(
            padding:
                const EdgeInsets.fromLTRB(
              16,
              10,
              16,
              24,
            ),
            itemCount:
                conversations.length,
            separatorBuilder:
                (context, index) =>
                    const SizedBox(height: 8),
            itemBuilder:
                (context, index) {
              final conversation =
                  conversations[index];

              final data =
                  conversation.data();

              final participants =
                  List<dynamic>.from(
                data['participants'] ?? [],
              );

              if (participants.length <
                  2) {
                return const SizedBox.shrink();
              }

              String? otherUserId;

              for (final id
                  in participants) {
                if (id.toString() !=
                    _auth.currentUser?.uid) {
                  otherUserId =
                      id.toString();
                  break;
                }
              }

              if (otherUserId == null) {
                return const SizedBox.shrink();
              }

              // ------------------------------------------------
              // STORED PARTICIPANT INFO
              // ------------------------------------------------

              final participantInfo =
                  Map<String, dynamic>.from(
                data['participantInfo'] ??
                    {},
              );

              final storedOtherInfo =
                  Map<String, dynamic>.from(
                participantInfo[
                        otherUserId] ??
                    {},
              );

              final storedName =
                  (storedOtherInfo['name'] ??
                          '')
                      .toString()
                      .trim();

              final storedUsername =
                  (storedOtherInfo[
                              'username'] ??
                          '')
                      .toString()
                      .trim();

              final storedImage =
                  storedOtherInfo[
                          'profileImage']
                      ?.toString();

              // ------------------------------------------------
              // USER INFORMATION
              // ------------------------------------------------

              return FutureBuilder<
                  Map<String, dynamic>>(
                future:
                    _getUserInfo(
                  otherUserId!,
                ),
                builder: (
                  context,
                  userSnapshot,
                ) {
                  final userData =
                      userSnapshot.data ??
                          {};

                  final firebaseName =
                      (userData['name'] ??
                              '')
                          .toString()
                          .trim();

                  final firebaseUsername =
                      (userData[
                                  'username'] ??
                              '')
                          .toString()
                          .trim();

                  String otherName;

                  if (storedName
                      .isNotEmpty) {
                    otherName = storedName;
                  } else if (firebaseName
                      .isNotEmpty) {
                    otherName =
                        firebaseName;
                  } else if (storedUsername
                      .isNotEmpty) {
                    otherName =
                        storedUsername;
                  } else if (firebaseUsername
                      .isNotEmpty) {
                    otherName =
                        firebaseUsername;
                  } else {
                    otherName = 'User';
                  }

                  // ------------------------------------------------
                  // PROFILE IMAGE
                  // ------------------------------------------------

                  String? otherImage;

                  if (storedImage !=
                          null &&
                      storedImage
                          .trim()
                          .isNotEmpty) {
                    otherImage =
                        storedImage;
                  } else {
                    final firebaseImage =
                        userData[
                                'profileImage']
                            ?.toString();

                    if (firebaseImage !=
                            null &&
                        firebaseImage
                            .trim()
                            .isNotEmpty) {
                      otherImage =
                          firebaseImage;
                    }
                  }

                  return _ConversationTile(
                    key: ValueKey(
                      conversation.id,
                    ),
                    conversationId:
                        conversation.id,
                    otherUserId:
                        otherUserId!,
                    userName:
                        otherName,
                    userImage:
                        otherImage,
                    lastMessage:
                        (data[
                                    'lastMessage'] ??
                                '')
                            .toString(),
                    lastMessageTime:
                        data[
                                'lastMessageTime']
                            as Timestamp?,
                    chatService:
                        _chatService,
                    cardColor:
                        cardColor,
                    primaryText:
                        primaryText,
                    secondaryText:
                        secondaryText,
                    iconBackground:
                        iconBackground,
                    iconColor:
                        iconColor,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ChatPage(
                            otherUserId:
                                otherUserId!,
                            otherUserName:
                                otherName,
                            otherUserImage:
                                otherImage,
                          ),
                        ),
                      );
                    },
                    onDelete: () {
                      _deleteConversation(
                        conversation.id,
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(
    Color primaryText,
    Color secondaryText,
    Color iconBackground,
    Color iconColor,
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
              width: 78,
              height: 78,
              decoration:
                  BoxDecoration(
                color:
                    iconBackground,
                shape:
                    BoxShape.circle,
              ),
              child: Icon(
                Icons
                    .chat_bubble_outline_rounded,
                size: 34,
                color: iconColor,
              ),
            ),
            const SizedBox(
              height: 18,
            ),
            Text(
              'No messages yet',
              style: TextStyle(
                color: primaryText,
                fontSize: 19,
                fontWeight:
                    FontWeight.w600,
              ),
            ),
            const SizedBox(
              height: 7,
            ),
            Text(
              'Start a conversation with another user.',
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                color: secondaryText,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// CONVERSATION TILE
// ============================================================

class _ConversationTile
    extends StatelessWidget {
  final String conversationId;
  final String otherUserId;
  final String userName;
  final String? userImage;
  final String lastMessage;
  final Timestamp? lastMessageTime;
  final ChatService chatService;

  final Color cardColor;
  final Color primaryText;
  final Color secondaryText;
  final Color iconBackground;
  final Color iconColor;

  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _ConversationTile({
    super.key,
    required this.conversationId,
    required this.otherUserId,
    required this.userName,
    required this.userImage,
    required this.lastMessage,
    required this.lastMessageTime,
    required this.chatService,
    required this.cardColor,
    required this.primaryText,
    required this.secondaryText,
    required this.iconBackground,
    required this.iconColor,
    required this.onTap,
    required this.onDelete,
  });

  String _formatTime(
    Timestamp? timestamp,
  ) {
    if (timestamp == null) {
      return '';
    }

    final dateTime =
        timestamp.toDate();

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

    if (messageDate == today) {
      final hour =
          dateTime.hour > 12
              ? dateTime.hour - 12
              : dateTime.hour == 0
                  ? 12
                  : dateTime.hour;

      final minute = dateTime.minute
          .toString()
          .padLeft(2, '0');

      final period =
          dateTime.hour >= 12
              ? 'PM'
              : 'AM';

      return '$hour:$minute $period';
    }

    if (today
            .difference(messageDate)
            .inDays ==
        1) {
      return 'Yesterday';
    }

    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return StreamBuilder<int>(
      stream: chatService
          .getUnreadMessageCount(
        otherUserId,
      ),
      builder: (
        context,
        snapshot,
      ) {
        final unreadCount =
            snapshot.data ?? 0;

        final hasUnread =
            unreadCount > 0;

        return Dismissible(
          key: Key(conversationId),
          direction:
              DismissDirection.endToStart,
          confirmDismiss:
              (direction) async {
            return await showDialog<
                bool>(
              context: context,
              builder: (context) {
                return AlertDialog(
                  title: const Text(
                    'Delete conversation?',
                  ),
                  content: const Text(
                    'This will remove the conversation from your chats.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(
                        context,
                        false,
                      ),
                      child:
                          const Text(
                        'Cancel',
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          Navigator.pop(
                        context,
                        true,
                      ),
                      child:
                          const Text(
                        'Delete',
                      ),
                    ),
                  ],
                );
              },
            );
          },
          onDismissed: (_) =>
              onDelete(),
          background: Container(
            margin:
                const EdgeInsets.symmetric(
              vertical: 2,
            ),
            decoration:
                BoxDecoration(
              color:
                  Colors.red.shade400,
              borderRadius:
                  BorderRadius.circular(
                18,
              ),
            ),
            alignment:
                Alignment.centerRight,
            padding:
                const EdgeInsets.only(
              right: 24,
            ),
            child: const Icon(
              Icons
                  .delete_outline_rounded,
              color: Colors.white,
            ),
          ),
          child: Material(
            color: cardColor,
            borderRadius:
                BorderRadius.circular(
              18,
            ),
            child: InkWell(
              borderRadius:
                  BorderRadius.circular(
                18,
              ),
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    // ------------------------------------------------
                    // PROFILE IMAGE
                    // ------------------------------------------------

                    if (userImage != null &&
                        userImage!
                            .trim()
                            .isNotEmpty)
                      CircleAvatar(
                        radius: 27,
                        backgroundImage:
                            NetworkImage(
                          userImage!,
                        ),
                      )
                    else
                      CircleAvatar(
                        radius: 27,
                        backgroundColor:
                            iconBackground,
                        child: Icon(
                          Icons
                              .person_outline_rounded,
                          color:
                              iconColor,
                          size: 27,
                        ),
                      ),

                    const SizedBox(
                      width: 13,
                    ),

                    // ------------------------------------------------
                    // NAME + LAST MESSAGE
                    // ------------------------------------------------

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            userName,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style: TextStyle(
                              color:
                                  primaryText,
                              fontSize: 15,
                              fontWeight:
                                  hasUnread
                                      ? FontWeight
                                          .w800
                                      : FontWeight
                                          .w600,
                            ),
                          ),

                          const SizedBox(
                            height: 5,
                          ),

                          Text(
                            lastMessage.isEmpty
                                ? 'No messages'
                                : lastMessage,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style: TextStyle(
                              color:
                                  secondaryText,
                              fontSize: 13,
                              fontWeight:
                                  hasUnread
                                      ? FontWeight
                                          .w700
                                      : FontWeight
                                          .w400,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      width: 8,
                    ),

                    // ------------------------------------------------
                    // TIME + UNREAD BADGE
                    // ------------------------------------------------

                    Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .end,
                      mainAxisAlignment:
                          MainAxisAlignment
                              .center,
                      children: [
                        Text(
                          _formatTime(
                            lastMessageTime,
                          ),
                          style: TextStyle(
                            color:
                                secondaryText,
                            fontSize: 10,
                            fontWeight:
                                hasUnread
                                    ? FontWeight
                                        .w600
                                    : FontWeight
                                        .w400,
                          ),
                        ),

                        if (hasUnread) ...[
                          const SizedBox(
                            height: 7,
                          ),

                          Container(
                            constraints:
                                const BoxConstraints(
                              minWidth: 22,
                              minHeight: 22,
                            ),
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 6,
                            ),
                            decoration:
                                const BoxDecoration(
                              color:
                                  Colors.red,
                              shape:
                                  BoxShape
                                      .circle,
                            ),
                            alignment:
                                Alignment
                                    .center,
                            child: Text(
                              unreadCount >
                                      99
                                  ? '99+'
                                  : unreadCount
                                      .toString(),
                              style:
                                  const TextStyle(
                                color:
                                    Colors.white,
                                fontSize: 10,
                                fontWeight:
                                    FontWeight
                                        .w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
