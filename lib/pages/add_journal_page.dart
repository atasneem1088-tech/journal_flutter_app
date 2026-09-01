
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_quill/flutter_quill.dart';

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
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;

  final TextEditingController titleController =
      TextEditingController();

  late QuillController quillController;

  final FocusNode editorFocusNode = FocusNode();

  final ScrollController editorScrollController =
      ScrollController();

  DateTime selectedDate = DateTime.now();

  bool isSaving = false;

  User? get currentUser => auth.currentUser;

  // =========================================================
  // INIT
  // =========================================================

  @override
  void initState() {
    super.initState();

    if (widget.oldTitle != null) {
      titleController.text = widget.oldTitle!;
    }

    quillController = _createQuillController(
      widget.oldDescription,
    );

    if (widget.oldDate != null &&
        widget.oldDate!.trim().isNotEmpty) {
      final parsedDate = _parseDate(widget.oldDate!);

      if (parsedDate != null) {
        selectedDate = parsedDate;
      }
    }
  }

  // =========================================================
  // CREATE QUILL CONTROLLER
  // =========================================================

  QuillController _createQuillController(
    String? oldDescription,
  ) {
    if (oldDescription != null &&
        oldDescription.trim().isNotEmpty) {
      // -------------------------------------------------------
      // OLD RICH TEXT JSON
      // -------------------------------------------------------

      try {
        final dynamic decoded =
            jsonDecode(oldDescription);

        if (decoded is List) {
          final document = Document.fromJson(
            List<dynamic>.from(decoded),
          );

          return QuillController(
            document: document,
            selection: TextSelection.collapsed(
              offset: document.length > 0
                  ? document.length - 1
                  : 0,
            ),
          );
        }
      } catch (_) {
        // Not JSON.
      }

      // -------------------------------------------------------
      // OLD NORMAL TEXT
      // -------------------------------------------------------

      final document = Document();

      document.insert(
        0,
        oldDescription,
      );

      return QuillController(
        document: document,
        selection: TextSelection.collapsed(
          offset: document.length > 0
              ? document.length - 1
              : 0,
        ),
      );
    }

    // ---------------------------------------------------------
    // NEW JOURNAL
    // ---------------------------------------------------------

    return QuillController.basic();
  }

  // =========================================================
  // DISPOSE
  // =========================================================

  @override
  void dispose() {
    titleController.dispose();
    quillController.dispose();
    editorFocusNode.dispose();
    editorScrollController.dispose();
    super.dispose();
  }

  // =========================================================
  // DATE PARSER
  // =========================================================

  DateTime? _parseDate(String value) {
    try {
      final parts = value.trim().split(' ');

      if (parts.length != 3) {
        return null;
      }

      final day = int.tryParse(parts[0]);

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      final month = months.indexOf(parts[1]) + 1;

      final year = int.tryParse(parts[2]);

      if (day == null ||
          month <= 0 ||
          year == null) {
        return null;
      }

      return DateTime(
        year,
        month,
        day,
      );
    } catch (_) {
      return null;
    }
  }

  // =========================================================
  // DATE PICKER
  // =========================================================

  Future<void> pickDate() async {
    final DateTime? picked =
        await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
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

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  // =========================================================
  // FORMAT DATE
  // =========================================================

  String formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  // =========================================================
  // RICH TEXT JSON
  // =========================================================

  String getRichDescription() {
    return jsonEncode(
      quillController.document
          .toDelta()
          .toJson(),
    );
  }

  // =========================================================
  // PLAIN TEXT
  // =========================================================

  String getPlainDescription() {
    return quillController.document
        .toPlainText()
        .trim();
  }

  // =========================================================
  // INSERT EMOJI
  // =========================================================

  void insertEmoji(String emoji) {
    final selection =
        quillController.selection;

    int index = selection.baseOffset;

    if (index < 0) {
      index = quillController.document.length - 1;
    }

    if (index < 0) {
      index = 0;
    }

    quillController.document.insert(
      index,
      emoji,
    );

    quillController.updateSelection(
      TextSelection.collapsed(
        offset: index + emoji.length,
      ),
      ChangeSource.local,
    );

    editorFocusNode.requestFocus();
  }

  // =========================================================
  // EMOJI BAR
  // =========================================================

  Widget emojiBar() {
    final emojis = [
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
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFF3F7F3),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: emojis.map((emoji) {
            return Padding(
              padding: const EdgeInsets.only(
                right: 7,
              ),
              child: InkWell(
                onTap: isSaving
                    ? null
                    : () {
                        insertEmoji(emoji);
                      },
                borderRadius:
                    BorderRadius.circular(10),
                child: Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(10),
                    border: Border.all(
                      color:
                          const Color(0xFFE0E8E1),
                    ),
                  ),
                  child: Text(
                    emoji,
                    style: const TextStyle(
                      fontSize: 21,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // =========================================================
  // SAVE JOURNAL
  // =========================================================

  Future<void> saveJournal() async {
    final user = currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please login first.',
          ),
        ),
      );
      return;
    }

    final title =
        titleController.text.trim();

    final plainDescription =
        getPlainDescription();

    // -------------------------------------------------------
    // VALIDATION
    // -------------------------------------------------------

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter journal title.',
          ),
        ),
      );
      return;
    }

    if (plainDescription.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please write something in your journal.',
          ),
        ),
      );
      return;
    }

    if (isSaving) {
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      // =====================================================
      // EDIT JOURNAL
      // =====================================================

      if (widget.isEditing) {
        final journalRef = firestore
            .collection('journals')
            .doc(widget.oldId);

        final journalDoc =
            await journalRef.get();

        if (!journalDoc.exists) {
          throw Exception(
            'Journal not found.',
          );
        }

        final journal =
            journalDoc.data() ?? {};

        final String ownerId =
            journal['userId']
                    ?.toString()
                    .trim() ??
                '';

        // ---------------------------------------------------
        // COLLABORATORS
        // ---------------------------------------------------

        final dynamic collaboratorsData =
            journal['collaborators'];

        final List<String> collaborators =
            collaboratorsData is List
                ? collaboratorsData
                    .map(
                      (id) =>
                          id.toString().trim(),
                    )
                    .where(
                      (id) =>
                          id.isNotEmpty,
                    )
                    .toSet()
                    .toList()
                : <String>[];

        // ---------------------------------------------------
        // PERMISSION
        // ---------------------------------------------------

        final bool isOwner =
            ownerId == user.uid;

        final bool isCollaborator =
            collaborators.contains(
          user.uid,
        );

        if (!isOwner &&
            !isCollaborator) {
          if (!mounted) return;

          setState(() {
            isSaving = false;
          });

          ScaffoldMessenger.of(context)
              .showSnackBar(
            const SnackBar(
              content: Text(
                'You do not have permission to edit this journal.',
              ),
            ),
          );

          return;
        }

        // ---------------------------------------------------
        // UPDATE
        // ---------------------------------------------------

        await journalRef.update({
          'title': title,
          'description':
              getRichDescription(),
          'date':
              Timestamp.fromDate(
            selectedDate,
          ),
          'updatedAt':
              FieldValue.serverTimestamp(),
          'updatedBy':
              user.uid,
        });

        if (!mounted) return;

        setState(() {
          isSaving = false;
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Journal updated successfully.',
            ),
          ),
        );

        Navigator.pop(context);
        return;
      }

      // =====================================================
      // CREATE NEW JOURNAL
      // =====================================================

      final userDoc = await firestore
          .collection('users')
          .doc(user.uid)
          .get();

      String userName = 'User';

      if (userDoc.exists) {
        final data =
            userDoc.data() ?? {};

        final fetchedName =
            data['name']
                    ?.toString()
                    .trim() ??
                '';

        if (fetchedName.isNotEmpty) {
          userName = fetchedName;
        }
      }

      // -----------------------------------------------------
      // ADD JOURNAL
      // -----------------------------------------------------

      await firestore
          .collection('journals')
          .add({
        'userId': user.uid,
        'userName': userName,
        'title': title,
        'description':
            getRichDescription(),
        'date':
            Timestamp.fromDate(
          selectedDate,
        ),
        'collaborators': [],
        'createdAt':
            FieldValue.serverTimestamp(),
        'updatedAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Journal created successfully.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content:
              Text('Error saving journal: $e'),
        ),
      );
    }
  }

  // =========================================================
  // FIELD DECORATION
  // =========================================================

  InputDecoration fieldDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(
        icon,
        color:
            const Color(0xFF176B3A),
      ),
      filled: true,
      fillColor: Colors.white,
      hintStyle:
          const TextStyle(
        color:
            Color(0xFF9AA39D),
        fontSize: 14,
      ),
      border:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(15),
        borderSide:
            BorderSide.none,
      ),
      enabledBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(15),
        borderSide:
            const BorderSide(
          color:
              Color(0xFFE2EAE3),
        ),
      ),
      focusedBorder:
          OutlineInputBorder(
        borderRadius:
            BorderRadius.circular(15),
        borderSide:
            const BorderSide(
          color:
              Color(0xFF176B3A),
          width: 1.5,
        ),
      ),
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
    );
  }

  // =========================================================
  // RICH TEXT EDITOR
  // =========================================================

  Widget richTextEditor() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width =
            constraints.maxWidth;

        // Responsive editor height.
        // Web desktop = larger.
        // Narrow screen = smaller but still usable.
        final double editorHeight =
            width >= 1100
                ? 430
                : width >= 700
                    ? 380
                    : 320;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(15),
            border: Border.all(
              color:
                  const Color(0xFFE2EAE3),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // =================================================
              // TOOLBAR
              // =================================================

              Container(
                width: double.infinity,
                decoration:
                    const BoxDecoration(
                  color:
                      Color(0xFFF3F7F3),
                  borderRadius:
                      BorderRadius.only(
                    topLeft:
                        Radius.circular(15),
                    topRight:
                        Radius.circular(15),
                  ),
                ),
                child: SingleChildScrollView(
                  scrollDirection:
                      Axis.horizontal,
                  child:
                      QuillSimpleToolbar(
                    controller:
                        quillController,
                    config:
                        const QuillSimpleToolbarConfig(
                      // IMPORTANT:
                      // This exists in 11.5.1
                      multiRowsDisplay: true,

                      // Main formatting
                      showBoldButton: true,
                      showItalicButton: true,
                      showUnderLineButton: true,

                      // Heading
                      showHeaderStyle: true,

                      // Lists
                      showListNumbers: true,
                      showListBullets: true,
                      showListCheck: false,

                      // Alignment
                      showAlignmentButtons: true,

                      // Text colors
                      showColorButton: true,
                      showBackgroundColorButton: false,

                      // Link
                      showLink: true,

                      // Undo / Redo
                      showUndo: true,
                      showRedo: true,

                      // Hide unnecessary controls
                      showFontFamily: false,
                      showFontSize: false,
                      showStrikeThrough: false,
                      showInlineCode: false,
                      showClearFormat: false,
                      showCodeBlock: false,
                      showQuote: false,
                      showIndent: false,
                      showDirection: false,
                      showSearchButton: false,
                      showSubscript: false,
                      showSuperscript: false,

                      // Small spacing
                      toolbarRunSpacing: 3,
                      toolbarSectionSpacing: 3,
                    ),
                  ),
                ),
              ),

              // =================================================
              // EMOJIS
              // =================================================

              emojiBar(),

              // =================================================
              // EDITOR
              // =================================================

              SizedBox(
                width: double.infinity,
                height: editorHeight,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: QuillEditor(
                    controller:
                        quillController,
                    focusNode:
                        editorFocusNode,
                    scrollController:
                        editorScrollController,
                    config:
                        const QuillEditorConfig(
                      placeholder:
                          'Write your thoughts here...',

                      padding:
                          EdgeInsets.zero,

                      expands: false,

                      scrollable: true,

                      minHeight: 250,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final bool editing =
        widget.isEditing;

    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F8F4),

      // =====================================================
      // APP BAR
      // =====================================================

      appBar: AppBar(
        backgroundColor:
            const Color(0xFFF5F8F4),
        elevation: 0,
        leading:
            IconButton(
          onPressed:
              isSaving
                  ? null
                  : () {
                      Navigator.pop(
                        context,
                      );
                    },
          icon: const Icon(
            Icons
                .arrow_back_ios_new,
            color:
                Color(0xFF26352C),
            size: 20,
          ),
        ),
        title: Text(
          editing
              ? 'Edit Journal'
              : 'New Journal',
          style:
              const TextStyle(
            color:
                Color(0xFF26352C),
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      // =====================================================
      // BODY
      // =====================================================

      body:
          SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(
              maxWidth: 1150,
            ),
            child: Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                10,
                20,
                40,
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  // =================================================
                  // HEADER CARD
                  // =================================================

                  Container(
                    width:
                        double.infinity,
                    padding:
                        const EdgeInsets.all(
                      20,
                    ),
                    decoration:
                        BoxDecoration(
                      color:
                          const Color(
                        0xFFE8F3E9,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        22,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          height: 52,
                          width: 52,
                          decoration:
                              BoxDecoration(
                            color:
                                Colors.white,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              15,
                            ),
                          ),
                          child:
                              const Icon(
                            Icons
                                .auto_stories_outlined,
                            color:
                                Color(
                              0xFF176B3A,
                            ),
                            size: 27,
                          ),
                        ),

                        const SizedBox(
                          width: 14,
                        ),

                        Expanded(
                          child:
                              Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              Text(
                                editing
                                    ? 'Update your journal'
                                    : 'Write your thoughts',
                                style:
                                    const TextStyle(
                                  fontSize: 18,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                  color:
                                      Color(
                                    0xFF26352C,
                                  ),
                                ),
                              ),

                              const SizedBox(
                                height: 4,
                              ),

                              Text(
                                editing
                                    ? 'Make changes to your journal entry.'
                                    : 'Capture your thoughts and memories.',
                                style:
                                    const TextStyle(
                                  fontSize: 11,
                                  height: 1.4,
                                  color:
                                      Color(
                                    0xFF657068,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 25,
                  ),

                  // =================================================
                  // TITLE
                  // =================================================

                  const Text(
                    'Journal Title',
                    style:
                        TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          Color(
                        0xFF26352C,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  TextField(
                    controller:
                        titleController,
                    enabled:
                        !isSaving,
                    textCapitalization:
                        TextCapitalization
                            .sentences,
                    decoration:
                        fieldDecoration(
                      hint:
                          'Enter journal title',
                      icon:
                          Icons
                              .title_outlined,
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  // =================================================
                  // JOURNAL
                  // =================================================

                  const Text(
                    'Your Journal',
                    style:
                        TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          Color(
                        0xFF26352C,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  richTextEditor(),

                  const SizedBox(
                    height: 20,
                  ),

                  // =================================================
                  // DATE
                  // =================================================

                  const Text(
                    'Date',
                    style:
                        TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          Color(
                        0xFF26352C,
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  InkWell(
                    onTap:
                        isSaving
                            ? null
                            : pickDate,
                    borderRadius:
                        BorderRadius
                            .circular(
                      15,
                    ),
                    child:
                        Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 15,
                        vertical: 16,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            Colors.white,
                        borderRadius:
                            BorderRadius
                                .circular(
                          15,
                        ),
                        border:
                            Border.all(
                          color:
                              const Color(
                            0xFFE2EAE3,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons
                                .calendar_today_outlined,
                            color:
                                Color(
                              0xFF176B3A,
                            ),
                            size: 21,
                          ),

                          const SizedBox(
                            width: 12,
                          ),

                          Expanded(
                            child:
                                Text(
                              formatDate(
                                selectedDate,
                              ),
                              style:
                                  const TextStyle(
                                fontSize: 14,
                                fontWeight:
                                    FontWeight
                                        .w600,
                                color:
                                    Color(
                                  0xFF26352C,
                                ),
                              ),
                            ),
                          ),

                          const Icon(
                            Icons
                                .keyboard_arrow_down,
                            color:
                                Color(
                              0xFF7A857D,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 30,
                  ),

                  // =================================================
                  // COLLABORATION INFO
                  // =================================================

                  if (editing)
                    Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .all(
                        14,
                      ),
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFE8F3E9,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                      ),
                      child:
                          const Row(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Icon(
                            Icons
                                .group_outlined,
                            color:
                                Color(
                              0xFF176B3A,
                            ),
                            size: 20,
                          ),

                          SizedBox(
                            width: 10,
                          ),

                          Expanded(
                            child:
                                Text(
                              'If you are an accepted collaborator, '
                              'you can edit this journal. The journal '
                              'owner and collaborators will remain unchanged.',
                              style:
                                  TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                color:
                                    Color(
                                  0xFF536057,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  if (editing)
                    const SizedBox(
                      height: 20,
                    ),

                  // =================================================
                  // SAVE BUTTON
                  // =================================================

                  SizedBox(
                    width:
                        double.infinity,
                    height: 54,
                    child:
                        ElevatedButton(
                      onPressed:
                          isSaving
                              ? null
                              : saveJournal,
                      style:
                          ElevatedButton
                              .styleFrom(
                        backgroundColor:
                            const Color(
                          0xFF176B3A,
                        ),
                        disabledBackgroundColor:
                            const Color(
                          0xFF9CAF9F,
                        ),
                        foregroundColor:
                            Colors.white,
                        elevation: 0,
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius
                                  .circular(
                            15,
                          ),
                        ),
                      ),
                      child:
                          isSaving
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child:
                                      CircularProgressIndicator(
                                    strokeWidth:
                                        2.5,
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
                                      editing
                                          ? Icons
                                              .save_outlined
                                          : Icons
                                              .add,
                                      size: 21,
                                    ),

                                    const SizedBox(
                                      width: 8,
                                    ),

                                    Text(
                                      editing
                                          ? 'Update Journal'
                                          : 'Save Journal',
                                      style:
                                          const TextStyle(
                                        fontSize: 15,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),
                                  ],
                                ),
                    ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  if (!editing)
                    const Center(
                      child: Text(
                        'Your journal will be saved securely.',
                        style:
                            TextStyle(
                          fontSize: 11,
                          color:
                              Color(
                            0xFF8A948D,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

