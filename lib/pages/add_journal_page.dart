import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddJournalPage extends StatefulWidget {
  final String? oldId;
  final String? oldTitle;
  final String? oldDescription;
  final String? oldDate;

  const AddJournalPage({
    super.key,
    this.oldId,
    this.oldTitle,
    this.oldDescription,
    this.oldDate,
  });

  @override
  State<AddJournalPage> createState() => _AddJournalPageState();
}

class _AddJournalPageState extends State<AddJournalPage> {
  late TextEditingController titleController;
  late TextEditingController descriptionController;

  final FocusNode descriptionFocusNode = FocusNode();

  DateTime selectedDate = DateTime.now();

  bool isSaving = false;

  // Current text formatting states
  bool isBold = false;
  bool isItalic = false;
  bool isUnderline = false;
  bool isHeading = false;

  @override
  void initState() {
    super.initState();

    titleController = TextEditingController(
      text: widget.oldTitle ?? '',
    );

    descriptionController = TextEditingController(
      text: widget.oldDescription ?? '',
    );

    // Old date
    if (widget.oldDate != null) {
      final parts = widget.oldDate!.split(' ');

      if (parts.length == 3) {
        try {
          selectedDate = DateTime(
            int.parse(parts[2]),
            int.parse(parts[1]),
            int.parse(parts[0]),
          );
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    descriptionFocusNode.dispose();
    super.dispose();
  }

  // =====================================================
  // DATE PICKER
  // =====================================================

  Future<void> selectDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF176B3A),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF26352C),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
    }
  }

  // =====================================================
  // INSERT TEXT AT CURSOR
  // =====================================================

  void insertText(String text) {
    final selection = descriptionController.selection;

    if (!selection.isValid) {
      descriptionController.text += text;

      descriptionController.selection =
          TextSelection.collapsed(
        offset: descriptionController.text.length,
      );

      return;
    }

    final currentText = descriptionController.text;

    final newText = currentText.replaceRange(
      selection.start,
      selection.end,
      text,
    );

    descriptionController.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: selection.start + text.length,
      ),
    );

    descriptionFocusNode.requestFocus();
  }

  // =====================================================
  // ADD EMOJI
  // =====================================================

  void addEmoji(String emoji) {
    insertText('$emoji ');
  }

  // =====================================================
  // FORMATTING
  // =====================================================

  void toggleBold() {
    setState(() {
      isBold = !isBold;
    });
  }

  void toggleItalic() {
    setState(() {
      isItalic = !isItalic;
    });
  }

  void toggleUnderline() {
    setState(() {
      isUnderline = !isUnderline;
    });
  }

  void toggleHeading() {
    setState(() {
      isHeading = !isHeading;
    });
  }

  // =====================================================
  // EMOJI PICKER
  // =====================================================

  void showEmojiPicker() {
    final emojis = [
      '😀',
      '😃',
      '😄',
      '😁',
      '😂',
      '🤣',
      '😊',
      '😍',
      '🥰',
      '😘',
      '😎',
      '🤗',
      '🤔',
      '😢',
      '😭',
      '😡',
      '😴',
      '🥳',
      '❤️',
      '💚',
      '💙',
      '💜',
      '💛',
      '🖤',
      '✨',
      '🌸',
      '🌹',
      '🌻',
      '🌈',
      '☀️',
      '🌙',
      '⭐',
      '🔥',
      '💫',
      '🎉',
      '🎂',
      '🙏',
      '💪',
      '👍',
      '👏',
      '💕',
      '💔',
      '☕',
      '📖',
      '✍️',
      '🌿',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Choose Emoji',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF26352C),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                SizedBox(
                  height: 260,
                  child: GridView.builder(
                    itemCount: emojis.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemBuilder: (context, index) {
                      return InkWell(
                        onTap: () {
                          addEmoji(emojis[index]);
                          Navigator.pop(context);
                        },
                        borderRadius:
                            BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFF5F8F4),
                            borderRadius:
                                BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              emojis[index],
                              style: const TextStyle(
                                fontSize: 25,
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
          ),
        );
      },
    );
  }

  // =====================================================
  // SAVE / UPDATE JOURNAL
  // =====================================================

  Future<void> saveJournal() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill all fields',
          ),
        ),
      );

      return;
    }

    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please login first',
          ),
        ),
      );

      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      // =================================================
      // UPDATE
      // =================================================

      if (widget.oldId != null) {
        await FirebaseFirestore.instance
            .collection('journals')
            .doc(widget.oldId)
            .update({
          'title': titleController.text.trim(),
          'description':
              descriptionController.text.trim(),
          'date': Timestamp.fromDate(
            selectedDate,
          ),
          'userId': currentUser.uid,
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Journal updated successfully',
            ),
          ),
        );
      }

      // =================================================
      // CREATE NEW
      // =================================================

      else {
        await FirebaseFirestore.instance
            .collection('journals')
            .add({
          'title': titleController.text.trim(),
          'description':
              descriptionController.text.trim(),
          'date': Timestamp.fromDate(
            selectedDate,
          ),
          'userId': currentUser.uid,
          'createdAt':
              FieldValue.serverTimestamp(),
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Journal saved successfully',
            ),
          ),
        );
      }

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // =====================================================
  // TITLE INPUT
  // =====================================================

  Widget titleInput() {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        const Text(
          'Journal Title',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF26352C),
          ),
        ),

        const SizedBox(height: 8),

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE2E9E2),
            ),
          ),
          child: TextField(
            controller: titleController,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF26352C),
            ),
            decoration: const InputDecoration(
              hintText:
                  'Give your journal a title',
              hintStyle: TextStyle(
                color: Color(0xFF9AA39D),
                fontSize: 14,
              ),
              prefixIcon: Icon(
                Icons.title_outlined,
                color: Color(0xFF176B3A),
              ),
              border: InputBorder.none,
              contentPadding:
                  EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // FORMATTING TOOLBAR
  // =====================================================

  Widget formattingToolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 7,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF0F5F0),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(16),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // HEADING
            toolbarButton(
              icon: Icons.title,
              active: isHeading,
              onTap: toggleHeading,
              tooltip: 'Heading',
            ),

            // BOLD
            toolbarButton(
              icon: Icons.format_bold,
              active: isBold,
              onTap: toggleBold,
              tooltip: 'Bold',
            ),

            // ITALIC
            toolbarButton(
              icon: Icons.format_italic,
              active: isItalic,
              onTap: toggleItalic,
              tooltip: 'Italic',
            ),

            // UNDERLINE
            toolbarButton(
              icon: Icons.format_underlined,
              active: isUnderline,
              onTap: toggleUnderline,
              tooltip: 'Underline',
            ),

            const SizedBox(width: 5),

            Container(
              height: 25,
              width: 1,
              color: const Color(0xFFD5DED6),
            ),

            const SizedBox(width: 5),

            // EMOJI
            toolbarButton(
              icon: Icons.emoji_emotions_outlined,
              active: false,
              onTap: showEmojiPicker,
              tooltip: 'Emoji',
            ),

            // BULLET
            toolbarButton(
              icon: Icons.format_list_bulleted,
              active: false,
              onTap: () {
                insertText('• ');
              },
              tooltip: 'Bullet',
            ),

            // CHECKLIST
            toolbarButton(
              icon: Icons.check_box_outlined,
              active: false,
              onTap: () {
                insertText('☐ ');
              },
              tooltip: 'Checklist',
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // TOOLBAR BUTTON
  // =====================================================

  Widget toolbarButton({
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(10),
        child: Container(
          height: 40,
          width: 40,
          margin:
              const EdgeInsets.symmetric(
            horizontal: 2,
          ),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF176B3A)
                : Colors.transparent,
            borderRadius:
                BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 21,
            color: active
                ? Colors.white
                : const Color(0xFF536158),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // JOURNAL TEXT FIELD
  // =====================================================

  Widget journalEditor() {
    TextStyle textStyle;

    if (isHeading) {
      textStyle = const TextStyle(
        fontSize: 21,
        fontWeight: FontWeight.bold,
        color: Color(0xFF26352C),
        height: 1.6,
      );
    } else {
      textStyle = TextStyle(
        fontSize: 15,
        fontWeight: isBold
            ? FontWeight.bold
            : FontWeight.normal,
        fontStyle: isItalic
            ? FontStyle.italic
            : FontStyle.normal,
        decoration: isUnderline
            ? TextDecoration.underline
            : TextDecoration.none,
        color: const Color(0xFF26352C),
        height: 1.6,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E9E2),
        ),
      ),
      child: Column(
        children: [
          formattingToolbar(),

          const Divider(
            height: 1,
            color: Color(0xFFE2E9E2),
          ),

          TextField(
            controller: descriptionController,
            focusNode: descriptionFocusNode,
            maxLines: 12,
            minLines: 9,
            style: textStyle,
            decoration: const InputDecoration(
              hintText:
                  'Write your thoughts here...',
              hintStyle: TextStyle(
                color: Color(0xFF9AA39D),
                fontSize: 14,
              ),
              border: InputBorder.none,
              contentPadding:
                  EdgeInsets.all(17),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final bool isEditing =
        widget.oldId != null;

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

        title: Text(
          isEditing
              ? 'Edit Journal'
              : 'New Journal',
          style: const TextStyle(
            color: Color(0xFF26352C),
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding:
              const EdgeInsets.fromLTRB(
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
              // BANNER
              // =================================================

              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color:
                      const Color(0xFF176B3A),
                  borderRadius:
                      BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 52,
                      width: 52,
                      decoration:
                          BoxDecoration(
                        color: Colors.white
                            .withOpacity(0.15),
                        borderRadius:
                            BorderRadius.circular(
                          16,
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .auto_stories_outlined,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            isEditing
                                ? 'Update your thoughts'
                                : 'Write your thoughts',
                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize: 17,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),

                          const SizedBox(
                              height: 5),

                          const Text(
                            'Write freely, add emojis and make your journal beautiful.',
                            style:
                                TextStyle(
                              color: Color(
                                0xFFDCEDE2,
                              ),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // =================================================
              // TITLE
              // =================================================

              titleInput(),

              const SizedBox(height: 20),

              // =================================================
              // DATE
              // =================================================

              const Text(
                'Date',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF26352C),
                ),
              ),

              const SizedBox(height: 8),

              GestureDetector(
                onTap: selectDate,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration:
                      BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(
                      16,
                    ),
                    border: Border.all(
                      color: const Color(
                        0xFFE2E9E2,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        height: 40,
                        width: 40,
                        decoration:
                            BoxDecoration(
                          color: const Color(
                            0xFFE8F3E9,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            12,
                          ),
                        ),
                        child: const Icon(
                          Icons
                              .calendar_today_outlined,
                          color: Color(
                            0xFF176B3A,
                          ),
                          size: 20,
                        ),
                      ),

                      const SizedBox(
                          width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            const Text(
                              'Selected Date',
                              style:
                                  TextStyle(
                                fontSize: 11,
                                color: Color(
                                  0xFF8A938C,
                                ),
                              ),
                            ),

                            const SizedBox(
                                height: 3),

                            Text(
                              '${selectedDate.day} '
                              '${selectedDate.month} '
                              '${selectedDate.year}',
                              style:
                                  const TextStyle(
                                fontSize: 15,
                                fontWeight:
                                    FontWeight.w600,
                                color: Color(
                                  0xFF26352C,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Icon(
                        Icons
                            .keyboard_arrow_down,
                        color:
                            Color(0xFF176B3A),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // =================================================
              // JOURNAL EDITOR
              // =================================================

              const Text(
                'Your Journal',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF26352C),
                ),
              ),

              const SizedBox(height: 8),

              journalEditor(),

              const SizedBox(height: 25),

              // =================================================
              // SAVE
              // =================================================

              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed:
                      isSaving
                          ? null
                          : saveJournal,
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(
                      0xFF176B3A,
                    ),
                    disabledBackgroundColor:
                        const Color(
                      0xFF9AB7A4,
                    ),
                    foregroundColor:
                        Colors.white,
                    elevation: 0,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        16,
                      ),
                    ),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          height: 23,
                          width: 23,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color:
                                Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                          children: [
                            Icon(
                              isEditing
                                  ? Icons
                                      .check_circle_outline
                                  : Icons
                                      .save_outlined,
                              size: 21,
                            ),

                            const SizedBox(
                                width: 9),

                            Text(
                              isEditing
                                  ? 'Update Journal'
                                  : 'Save Journal',
                              style:
                                  const TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 12),

              // =================================================
              // CANCEL
              // =================================================

              SizedBox(
                width: double.infinity,
                height: 48,
                child: TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(
                            context,
                          );
                        },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color:
                          Color(0xFF6F7972),
                      fontSize: 14,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}