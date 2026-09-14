import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../app_theme_controller.dart';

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

  bool get isEditing => oldId != null;

  @override
  State<AddJournalPage> createState() => _AddJournalPageState();
}

class _AddJournalPageState extends State<AddJournalPage> {
  // =====================================================
  // FIREBASE
  // =====================================================

  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  final FirebaseAuth auth = FirebaseAuth.instance;

  // =====================================================
  // CONTROLLERS
  // =====================================================

  final TextEditingController titleController = TextEditingController();

  late QuillController quillController;

  final FocusNode editorFocusNode = FocusNode();

  final ScrollController editorScrollController = ScrollController();

  // =====================================================
  // JOURNAL STATE
  // =====================================================

  DateTime selectedDate = DateTime.now();

  bool isSaving = false;

  User? get currentUser => auth.currentUser;

  // =====================================================
  // INIT
  // =====================================================

  @override
  void initState() {
    super.initState();

    titleController.text = widget.oldTitle ?? '';

    quillController = _createQuillController(widget.oldDescription);

    if (widget.oldDate != null && widget.oldDate!.isNotEmpty) {
      selectedDate = _parseDate(widget.oldDate!);
    }
  }

  // =====================================================
  // CREATE QUILL CONTROLLER
  // =====================================================

  QuillController _createQuillController(String? oldDescription) {
    if (oldDescription == null || oldDescription.trim().isEmpty) {
      return QuillController.basic();
    }

    try {
      final decoded = jsonDecode(oldDescription);

      if (decoded is List) {
        return QuillController(
          document: Document.fromJson(decoded),
          selection: const TextSelection.collapsed(offset: 0),
        );
      }
    } catch (_) {
      // Not JSON, so treat it as plain text.
    }

    final document = Document()..insert(0, oldDescription);

    return QuillController(
      document: document,
      selection: TextSelection.collapsed(
        offset: document.length > 1 ? document.length - 1 : 0,
      ),
    );
  }

  // =====================================================
  // DISPOSE
  // =====================================================

  @override
  void dispose() {
    titleController.dispose();
    quillController.dispose();
    editorFocusNode.dispose();
    editorScrollController.dispose();

    super.dispose();
  }

  // =====================================================
  // PARSE DATE
  // =====================================================

  DateTime _parseDate(String value) {
    try {
      return DateTime.parse(value);
    } catch (_) {
      return DateTime.now();
    }
  }

  // =====================================================
  // PICK DATE
  // =====================================================

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.accent
                  : AppColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  // =====================================================
  // FORMAT DATE
  // =====================================================

  String formatDate(DateTime date) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[date.month - 1]} '
        '${date.day}, ${date.year}';
  }

  // =====================================================
  // RICH DESCRIPTION
  // =====================================================

  String getRichDescription() {
    return jsonEncode(quillController.document.toDelta().toJson());
  }

  // =====================================================
  // PLAIN DESCRIPTION
  // =====================================================

  String getPlainDescription() {
    return quillController.document.toPlainText().trim();
  }

  // =====================================================
  // INSERT EMOJI
  // =====================================================

  void insertEmoji(String emoji) {
    final text = quillController.document.toPlainText();

    final selection = quillController.selection;

    final offset = selection.baseOffset;

    final safeOffset = offset.clamp(0, text.length);

    quillController.replaceText(
      safeOffset,
      selection.extentOffset - safeOffset,
      emoji,
      TextSelection.collapsed(offset: safeOffset + emoji.length),
    );

    editorFocusNode.requestFocus();
  }

  // =====================================================
  // SAVE JOURNAL
  // =====================================================

  Future<void> saveJournal() async {
    if (isSaving) return;

    final user = currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please login first.')));

      return;
    }

    final title = titleController.text.trim();

    final description = getPlainDescription();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a journal title.')),
      );

      return;
    }

    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write something in your journal.'),
        ),
      );

      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final richDescription = getRichDescription();

      // ===================================================
      // EDIT EXISTING JOURNAL
      // ===================================================

      if (widget.isEditing) {
        final journalRef = firestore.collection('journals').doc(widget.oldId);

        final snapshot = await journalRef.get();

        if (!snapshot.exists) {
          throw Exception('Journal not found.');
        }

        final data = snapshot.data()!;

        final ownerId = data['userId'] as String?;

        final collaborators = List<String>.from(data['collaborators'] ?? []);

        final isOwner = ownerId == user.uid;

        final isCollaborator = collaborators.contains(user.uid);

        if (!isOwner && !isCollaborator) {
          throw Exception('You do not have permission to edit this journal.');
        }

        await journalRef.update({
          'title': title,
          'description': richDescription,
          'date': selectedDate.toIso8601String(),
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': user.uid,
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Journal updated successfully.')),
        );

        Navigator.pop(context);

        return;
      }

      // ===================================================
      // CREATE NEW JOURNAL
      // ===================================================

      final userSnapshot = await firestore
          .collection('users')
          .doc(user.uid)
          .get();

      String userName = 'User';

      if (userSnapshot.exists) {
        final userData = userSnapshot.data();

        if (userData != null) {
          userName = (userData['name'] ?? 'User').toString();
        }
      }

      await firestore.collection('journals').add({
        'userId': user.uid,
        'userName': userName,
        'title': title,
        'description': richDescription,
        'date': selectedDate.toIso8601String(),
        'collaborators': [],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Journal saved successfully.')),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Something went wrong.\n'
            '${e.toString()}',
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
  // COLORS
  // =====================================================

  Color get primaryColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? AppColors.accent : AppColors.primary;
  }

  Color get backgroundColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? AppColors.backgroundDark : AppColors.background;
  }

  Color get cardColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? AppColors.inputBackgroundDark : AppColors.inputBackground;
  }

  Color get textColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? AppColors.mainTextDark : AppColors.mainText;
  }

  Color get secondaryColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? AppColors.secondaryTextDark : AppColors.secondaryText;
  }

  Color get borderColor {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return isDark ? AppColors.borderDark : AppColors.border;
  }

  // =====================================================
  // TITLE FIELD
  // =====================================================

  Widget titleField() {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: TextField(
        controller: titleController,
        style: TextStyle(
          color: textColor,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Give your journal a title...',
          hintStyle: TextStyle(
            color: secondaryColor,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
        ),
      ),
    );
  }

  // =====================================================
  // RICH TEXT EDITOR
  // =====================================================

  Widget richTextEditor() {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: QuillSimpleToolbar(
              controller: quillController,
              config: const QuillSimpleToolbarConfig(
                multiRowsDisplay: false,
                showFontFamily: false,
                showFontSize: false,
                showBoldButton: true,
                showItalicButton: true,
                showUnderLineButton: true,
                showStrikeThrough: false,
                showColorButton: false,
                showBackgroundColorButton: false,
                showClearFormat: true,
                showAlignmentButtons: true,
                showHeaderStyle: false,
                showListNumbers: true,
                showListBullets: true,
                showListCheck: false,
                showCodeBlock: false,
                showQuote: true,
                showIndent: false,
                showLink: false,
                showUndo: true,
                showRedo: true,
                showSearchButton: false,
              ),
            ),
          ),

          SizedBox(
            height: 230,
            child: QuillEditor(
              controller: quillController,
              focusNode: editorFocusNode,
              scrollController: editorScrollController,
              config: QuillEditorConfig(
                placeholder: 'Write your thoughts here...',
                padding: const EdgeInsets.all(16),
                expands: false,
                autoFocus: false,
                scrollable: true,
              ),
            ),
          ),

          emojiBar(),
        ],
      ),
    );
  }

  // =====================================================
  // EMOJI BAR
  // =====================================================

  Widget emojiBar() {
    const emojis = [
      '😊',
      '❤️',
      '😂',
      '😍',
      '🥰',
      '✨',
      '🌸',
      '🌿',
      '☀️',
      '🌙',
      '⭐',
      '💭',
      '📝',
      '🎉',
      '🙏',
      '💚',
    ];

    return Container(
      height: 48,
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        scrollDirection: Axis.horizontal,
        itemCount: emojis.length,
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (context, index) {
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              insertEmoji(emojis[index]);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              alignment: Alignment.center,
              child: Text(emojis[index], style: const TextStyle(fontSize: 21)),
            ),
          );
        },
      ),
    );
  }

  // =====================================================
  // DATE CARD
  // =====================================================

  Widget dateCard() {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: pickDate,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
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
              child: Icon(
                LucideIcons.calendarDays,
                color: primaryColor,
                size: 20,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Journal Date',
                    style: TextStyle(color: secondaryColor, fontSize: 11),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatDate(selectedDate),
                    style: TextStyle(
                      color: textColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            Icon(LucideIcons.chevronRight, color: secondaryColor, size: 19),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // EDITING INFO
  // =====================================================

  Widget editingInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primaryColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: primaryColor.withOpacity(0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.users, color: primaryColor, size: 19),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              'You can edit this journal because you are the owner or an accepted collaborator.',
              style: TextStyle(
                color: secondaryColor,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // SECTION TITLE
  // =====================================================

  Widget sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: textColor,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: TextStyle(color: secondaryColor, fontSize: 11.5)),
      ],
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing;

    return Scaffold(
      backgroundColor: backgroundColor,

      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: textColor,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 22),
          onPressed: () => Navigator.pop(context),
        ),

        title: Text(
          isEditing ? 'EDIT JOURNAL' : 'NEW JOURNAL',
          style: TextStyle(
            color: textColor,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // =================================================
              // INTRO CARD
              // =================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: primaryColor.withOpacity(0.18)),
                ),
                child: Row(
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.penLine,
                        color: Colors.white,
                        size: 21,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEditing
                                ? 'Continue your story'
                                : 'Capture your thoughts',
                            style: TextStyle(
                              color: textColor,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            isEditing
                                ? 'Make changes to your journal entry.'
                                : 'Write freely and keep your memories safe.',
                            style: TextStyle(
                              color: secondaryColor,
                              fontSize: 11.5,
                              height: 1.35,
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
              sectionTitle(
                'Journal Title',
                'Give your entry a meaningful title.',
              ),

              const SizedBox(height: 10),

              titleField(),

              const SizedBox(height: 25),

              // =================================================
              // JOURNAL
              // =================================================
              sectionTitle(
                'Your Journal',
                'Write your thoughts, feelings and experiences.',
              ),

              const SizedBox(height: 10),

              richTextEditor(),

              const SizedBox(height: 25),

              // =================================================
              // DATE
              // =================================================
              sectionTitle('Date', 'Choose the date for this journal entry.'),

              const SizedBox(height: 10),

              dateCard(),

              // =================================================
              // EDITING INFO
              // =================================================
              if (isEditing) ...[const SizedBox(height: 18), editingInfoCard()],

              const SizedBox(height: 28),

              // =================================================
              // SAVE / UPDATE
              // =================================================
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: isSaving ? null : saveJournal,
                  icon: isSaving
                      ? const SizedBox(
                          height: 19,
                          width: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          isEditing ? LucideIcons.save : LucideIcons.check,
                          size: 19,
                        ),
                  label: Text(
                    isSaving
                        ? 'Saving...'
                        : isEditing
                        ? 'Update Journal'
                        : 'Save Journal',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: primaryColor.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    elevation: 0,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // =================================================
              // SECURE FOOTER
              // =================================================
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    LucideIcons.lockKeyhole,
                    size: 13,
                    color: secondaryColor,
                  ),

                  const SizedBox(width: 5),

                  Text(
                    'Your journal is securely saved.',
                    style: TextStyle(color: secondaryColor, fontSize: 10.5),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
