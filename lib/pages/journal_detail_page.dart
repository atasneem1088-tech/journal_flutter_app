import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class JournalDetailPage extends StatefulWidget {
  final String journalId;
  final String name;
  final String title;
  final String description;
  final String date;

  const JournalDetailPage({
    super.key,
    required this.journalId,
    required this.name,
    required this.title,
    required this.description,
    required this.date,
  });

  @override
  State<JournalDetailPage> createState() =>
      _JournalDetailPageState();
}

class _JournalDetailPageState extends State<JournalDetailPage> {
  // =====================================================
  // LIKE / UNLIKE
  // =====================================================

  Future<void> toggleLike() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final reference = FirebaseFirestore.instance
        .collection('journals')
        .doc(widget.journalId)
        .collection('likes')
        .doc(user.uid);

    final document = await reference.get();

    if (document.exists) {
      await reference.delete();
    } else {
      await reference.set({
        'userId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // =====================================================
  // CHECK LIKE
  // =====================================================

  Future<bool> isLiked() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return false;

    final document = await FirebaseFirestore.instance
        .collection('journals')
        .doc(widget.journalId)
        .collection('likes')
        .doc(user.uid)
        .get();

    return document.exists;
  }

  // =====================================================
  // EMOJI PICKER
  // =====================================================

  void showEmojiPicker(
    BuildContext context,
    TextEditingController controller,
  ) {
    final List<String> emojis = [
      '😀',
      '😃',
      '😄',
      '😁',
      '😆',
      '😅',
      '😂',
      '🤣',
      '😊',
      '😇',
      '🙂',
      '🙃',
      '😉',
      '😌',
      '😍',
      '🥰',
      '😘',
      '😎',
      '🤗',
      '🤔',
      '😐',
      '😑',
      '😶',
      '🙄',
      '😏',
      '😢',
      '😭',
      '😤',
      '😡',
      '🤍',
      '❤️',
      '🧡',
      '💛',
      '💚',
      '💙',
      '💜',
      '🖤',
      '🤎',
      '💕',
      '💖',
      '💗',
      '💓',
      '💯',
      '✨',
      '⭐',
      '🌟',
      '🔥',
      '🎉',
      '🎊',
      '🌸',
      '🌷',
      '🌹',
      '🌻',
      '🍀',
      '🌈',
      '☀️',
      '🌙',
      '☁️',
      '🌧️',
      '☕',
      '🍰',
      '🍕',
      '🍔',
      '🍎',
      '🎂',
      '🎁',
      '🎈',
      '📚',
      '✍️',
      '📝',
      '💡',
      '🎯',
      '🏆',
      '🙌',
      '👏',
      '👍',
      '👎',
      '🙏',
      '💪',
      '👋',
      '💫',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // =================================================
                // EMOJI HEADER
                // =================================================

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Choose an Emoji',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF26352C),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xFF26352C),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 5),

                // =================================================
                // EMOJIS
                // =================================================

                SizedBox(
                  height: 280,
                  child: GridView.builder(
                    itemCount: emojis.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 8,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemBuilder: (context, index) {
                      return InkWell(
                        borderRadius:
                            BorderRadius.circular(12),
                        onTap: () {
                          final emoji = emojis[index];

                          final text = controller.text;

                          final selection =
                              controller.selection;

                          if (!selection.isValid) {
                            controller.text =
                                '$text$emoji';

                            controller.selection =
                                TextSelection.collapsed(
                              offset:
                                  controller.text.length,
                            );
                          } else {
                            final newText =
                                text.replaceRange(
                              selection.start,
                              selection.end,
                              emoji,
                            );

                            controller.text = newText;

                            controller.selection =
                                TextSelection.collapsed(
                              offset:
                                  selection.start +
                                      emoji.length,
                            );
                          }

                          Navigator.pop(context);
                        },
                        child: Center(
                          child: Text(
                            emojis[index],
                            style: const TextStyle(
                              fontSize: 27,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // COMMENTS
  // =====================================================

  Future<void> showComments(
    BuildContext context,
  ) async {
    final controller = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom:
                MediaQuery.of(context).viewInsets.bottom +
                    20,
          ),
          child: SizedBox(
            height:
                MediaQuery.of(context).size.height * 0.70,
            child: Column(
              children: [
                // =================================================
                // HEADER
                // =================================================

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 40,
                          width: 40,
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFE7F2E7),
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.chat_bubble_outline,
                            color: Color(0xFF176B3A),
                            size: 21,
                          ),
                        ),

                        const SizedBox(width: 10),

                        const Text(
                          'Comments',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF26352C),
                          ),
                        ),
                      ],
                    ),

                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(
                        Icons.close,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // =================================================
                // COMMENTS LIST
                // =================================================

                Expanded(
                  child: StreamBuilder<
                      QuerySnapshot<
                          Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('journals')
                        .doc(widget.journalId)
                        .collection('comments')
                        .orderBy(
                          'createdAt',
                          descending: false,
                        )
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child:
                              CircularProgressIndicator(
                            color: Color(0xFF176B3A),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error: ${snapshot.error}',
                          ),
                        );
                      }

                      if (!snapshot.hasData ||
                          snapshot.data!.docs.isEmpty) {
                        return const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons
                                    .chat_bubble_outline,
                                size: 45,
                                color: Color(0xFFB7C2BA),
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No comments yet',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 14,
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Be the first to comment 💬',
                                style: TextStyle(
                                  color:
                                      Color(0xFF176B3A),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final comments =
                          snapshot.data!.docs;

                      return ListView.builder(
                        itemCount: comments.length,
                        itemBuilder:
                            (context, index) {
                          final comment =
                              comments[index].data();

                          final name =
                              comment['userName']
                                      ?.toString() ??
                                  'User';

                          final text =
                              comment['text']
                                      ?.toString() ??
                                  '';

                          return Container(
                            margin:
                                const EdgeInsets.only(
                              bottom: 10,
                            ),
                            padding:
                                const EdgeInsets.all(
                              13,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  const Color(
                                0xFFF5F8F4,
                              ),
                              borderRadius:
                                  BorderRadius.circular(
                                15,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                // USER ICON
                                Container(
                                  height: 38,
                                  width: 38,
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        const Color(
                                      0xFFE7F2E7,
                                    ),
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      11,
                                    ),
                                  ),
                                  child:
                                      const Icon(
                                    Icons
                                        .person_outline,
                                    color:
                                        Color(
                                      0xFF176B3A,
                                    ),
                                    size: 21,
                                  ),
                                ),

                                const SizedBox(
                                    width: 10),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                    children: [
                                      Text(
                                        name,
                                        style:
                                            const TextStyle(
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                          color:
                                              Color(
                                            0xFF176B3A,
                                          ),
                                        ),
                                      ),

                                      const SizedBox(
                                          height: 5),

                                      Text(
                                        text,
                                        style:
                                            const TextStyle(
                                          fontSize: 14,
                                          height: 1.4,
                                          color:
                                              Color(
                                            0xFF26352C,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 10),

                // =================================================
                // COMMENT INPUT
                // =================================================

                Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.end,
                  children: [
                    // =================================================
                    // TEXT FIELD + EMOJI BUTTON
                    // =================================================

                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFF5F8F4),
                          borderRadius:
                              BorderRadius.circular(17),
                        ),
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.end,
                          children: [
                            // EMOJI BUTTON
                            IconButton(
                              onPressed: () {
                                showEmojiPicker(
                                  context,
                                  controller,
                                );
                              },
                              icon: const Text(
                                '😊',
                                style: TextStyle(
                                  fontSize: 24,
                                ),
                              ),
                              tooltip:
                                  'Add Emoji',
                            ),

                            // TEXT FIELD
                            Expanded(
                              child: TextField(
                                controller:
                                    controller,
                                minLines: 1,
                                maxLines: 4,
                                textCapitalization:
                                    TextCapitalization
                                        .sentences,
                                decoration:
                                    const InputDecoration(
                                  hintText:
                                      'Write a comment...',
                                  border:
                                      InputBorder.none,
                                  contentPadding:
                                      EdgeInsets
                                          .symmetric(
                                    horizontal: 4,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    // =================================================
                    // SEND BUTTON
                    // =================================================

                    Container(
                      height: 50,
                      width: 50,
                      decoration: BoxDecoration(
                        color:
                            const Color(0xFF176B3A),
                        borderRadius:
                            BorderRadius.circular(15),
                      ),
                      child: IconButton(
                        onPressed: () async {
                          final text =
                              controller.text.trim();

                          if (text.isEmpty) {
                            return;
                          }

                          final user =
                              FirebaseAuth
                                  .instance
                                  .currentUser;

                          if (user == null) {
                            return;
                          }

                          String userName = 'User';

                          try {
                            final userDoc =
                                await FirebaseFirestore
                                    .instance
                                    .collection('users')
                                    .doc(user.uid)
                                    .get();

                            userName =
                                userDoc.data()?['name']
                                        ?.toString() ??
                                    'User';
                          } catch (_) {}

                          await FirebaseFirestore
                              .instance
                              .collection('journals')
                              .doc(widget.journalId)
                              .collection('comments')
                              .add({
                            'userId': user.uid,
                            'userName': userName,
                            'text': text,
                            'createdAt':
                                FieldValue
                                    .serverTimestamp(),
                          });

                          controller.clear();
                        },
                        icon: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    controller.dispose();
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F8F4),

      appBar: AppBar(
        backgroundColor:
            const Color(0xFFF5F8F4),
        elevation: 0,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF26352C),
            size: 20,
          ),
        ),

        title: const Text(
          'Journal Details',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF26352C),
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          20,
          10,
          20,
          30,
        ),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            // =================================================
            // USER CARD
            // =================================================

            Container(
              padding:
                  const EdgeInsets.all(16),

              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(18),
                border:
                    Border.all(
                  color:
                      const Color(0xFFE4EBE5),
                ),
              ),

              child: Row(
                children: [
                  Container(
                    height: 48,
                    width: 48,
                    decoration:
                        BoxDecoration(
                      color:
                          const Color(0xFFE7F2E7),
                      borderRadius:
                          BorderRadius.circular(14),
                    ),
                    child:
                        const Icon(
                      Icons.person_outline,
                      color:
                          Color(0xFF176B3A),
                      size: 27,
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          style:
                              const TextStyle(
                            fontSize: 15,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                Color(0xFF26352C),
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          widget.date,
                          style:
                              const TextStyle(
                            fontSize: 11,
                            color:
                                Color(0xFF7A847D),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // =================================================
            // TITLE
            // =================================================

            Text(
              widget.title,
              style:
                  const TextStyle(
                fontSize: 27,
                height: 1.25,
                fontWeight:
                    FontWeight.bold,
                color:
                    Color(0xFF26352C),
              ),
            ),

            const SizedBox(height: 18),

            // =================================================
            // FULL DESCRIPTION
            // =================================================

            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.all(20),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(20),
                border:
                    Border.all(
                  color:
                      const Color(0xFFE4EBE5),
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        Colors.black.withOpacity(
                      0.03,
                    ),
                    blurRadius: 12,
                    offset:
                        const Offset(0, 5),
                  ),
                ],
              ),
              child: Text(
                widget.description.isEmpty
                    ? 'No description'
                    : widget.description,
                style:
                    const TextStyle(
                  fontSize: 16,
                  height: 1.8,
                  color:
                      Color(0xFF4F5B53),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // LIKE + COMMENT
            // =================================================

            Container(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration:
                  BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(16),
                border:
                    Border.all(
                  color:
                      const Color(0xFFE4EBE5),
                ),
              ),

              child: Row(
                children: [
                  // =================================================
                  // LIKE
                  // =================================================

                  StreamBuilder<
                      QuerySnapshot<
                          Map<String, dynamic>>>(
                    stream: FirebaseFirestore
                        .instance
                        .collection('journals')
                        .doc(widget.journalId)
                        .collection('likes')
                        .snapshots(),

                    builder:
                        (context, snapshot) {
                      final count =
                          snapshot.data?.docs
                                  .length ??
                              0;

                      return FutureBuilder<bool>(
                        future: isLiked(),

                        builder:
                            (context,
                                likedSnapshot) {
                          final liked =
                              likedSnapshot
                                      .data ??
                                  false;

                          return InkWell(
                            onTap:
                                toggleLike,

                            borderRadius:
                                BorderRadius
                                    .circular(
                              12,
                            ),

                            child:
                                Padding(
                              padding:
                                  const EdgeInsets
                                      .all(8),

                              child:
                                  Row(
                                children: [
                                  Icon(
                                    liked
                                        ? Icons
                                            .favorite
                                        : Icons
                                            .favorite_border,
                                    color:
                                        liked
                                            ? Colors
                                                .redAccent
                                            : const Color(
                                                0xFF7A857D,
                                              ),
                                    size: 22,
                                  ),

                                  const SizedBox(
                                      width: 6),

                                  Text(
                                    '$count Likes',
                                    style:
                                        const TextStyle(
                                      fontSize: 12,
                                      color:
                                          Color(
                                        0xFF7A857D,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),

                  const SizedBox(width: 12),

                  // =================================================
                  // COMMENTS
                  // =================================================

                  StreamBuilder<
                      QuerySnapshot<
                          Map<String, dynamic>>>(
                    stream: FirebaseFirestore
                        .instance
                        .collection('journals')
                        .doc(widget.journalId)
                        .collection('comments')
                        .snapshots(),

                    builder:
                        (context, snapshot) {
                      final count =
                          snapshot.data?.docs
                                  .length ??
                              0;

                      return InkWell(
                        onTap: () {
                          showComments(context);
                        },

                        borderRadius:
                            BorderRadius.circular(
                          12,
                        ),

                        child:
                            Padding(
                          padding:
                              const EdgeInsets.all(
                            8,
                          ),

                          child: Row(
                            children: [
                              const Icon(
                                Icons
                                    .chat_bubble_outline,
                                color:
                                    Color(0xFF7A857D),
                                size: 21,
                              ),

                              const SizedBox(
                                  width: 6),

                              Text(
                                '$count Comments',
                                style:
                                    const TextStyle(
                                  fontSize: 12,
                                  color:
                                      Color(
                                    0xFF7A857D,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}