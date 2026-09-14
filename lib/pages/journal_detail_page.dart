import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'add_journal_page.dart';
import 'collaboration_details_page.dart';
import 'user_profile_page.dart';
import '../app_theme_controller.dart';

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
  State<JournalDetailPage> createState() => _JournalDetailPageState();
}

class _JournalDetailPageState extends State<JournalDetailPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  User? get currentUser => FirebaseAuth.instance.currentUser;

  bool isLoading = true;
  bool requestSending = false;
  bool deletingJournal = false;

  String ownerId = '';
  String ownerName = '';
  String requestStatus = '';

  String journalTitle = '';
  String journalDescription = '';
  String journalDate = '';

  List<String> collaboratorIds = [];

  // =========================================================
  // QUILL DETAIL CONTROLLER
  // =========================================================

  late QuillController detailQuillController;

  final FocusNode detailFocusNode = FocusNode();

  final ScrollController detailScrollController = ScrollController();

  @override
  void initState() {
    super.initState();

    detailQuillController = createQuillController(widget.description);

    loadJournalData();
  }

  @override
  void dispose() {
    detailQuillController.dispose();
    detailFocusNode.dispose();
    detailScrollController.dispose();
    super.dispose();
  }

  // =========================================================
  // CREATE QUILL CONTROLLER
  // =========================================================

  QuillController createQuillController(String description) {
    try {
      final decoded = jsonDecode(description);

      if (decoded is List) {
        final document = Document.fromJson(
          List<dynamic>.from(decoded),
        );

        return QuillController(
          document: document,
          selection: const TextSelection.collapsed(
            offset: 0,
          ),
          readOnly: true,
        );
      }
    } catch (_) {}

    final document = Document();

    if (description.trim().isNotEmpty) {
      document.insert(0, description);
    }

    return QuillController(
      document: document,
      selection: const TextSelection.collapsed(
        offset: 0,
      ),
      readOnly: true,
    );
  }

  // =========================================================
  // UPDATE QUILL DESCRIPTION
  // =========================================================

  void updateQuillDescription(String description) {
    detailQuillController.dispose();

    detailQuillController =
        createQuillController(description);
  }

  // =========================================================
  // LOAD JOURNAL DATA
  // =========================================================

  Future<void> loadJournalData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      ownerId = '';
      ownerName = '';
      requestStatus = '';
      collaboratorIds = [];
      journalTitle = widget.title;
      journalDescription = widget.description;
      journalDate = widget.date;
    });

    try {
      final user = currentUser;

      final journalDoc = await firestore
          .collection('journals')
          .doc(widget.journalId)
          .get();

      if (!journalDoc.exists) {
        if (!mounted) return;

        setState(() {
          isLoading = false;
        });

        return;
      }

      final data = journalDoc.data() ?? {};

      journalTitle =
          data['title']?.toString().trim() ??
              widget.title;

      journalDescription =
          data['description']?.toString().trim() ??
              widget.description;

      updateQuillDescription(journalDescription);

      final rawDate = data['date'];

      if (rawDate is Timestamp) {
        final d = rawDate.toDate();

        journalDate =
            '${d.day}/${d.month}/${d.year}';
      } else {
        journalDate =
            rawDate?.toString().trim() ??
                widget.date;
      }

      ownerId =
          data['userId']?.toString().trim() ?? '';

      final dynamic collaboratorsData =
          data['collaborators'];

      if (collaboratorsData is List) {
        collaboratorIds = collaboratorsData
            .map(
              (id) => id.toString().trim(),
            )
            .where(
              (id) => id.isNotEmpty,
            )
            .toSet()
            .toList();
      } else {
        collaboratorIds = [];
      }

      if (ownerId.isNotEmpty) {
        collaboratorIds.remove(ownerId);
      }

      if (ownerId.isNotEmpty) {
        final ownerDoc = await firestore
            .collection('users')
            .doc(ownerId)
            .get();

        if (ownerDoc.exists) {
          final ownerData =
              ownerDoc.data() ?? {};

          ownerName =
              ownerData['name']
                      ?.toString()
                      .trim() ??
                  'Journal Owner';

          if (ownerName.isEmpty) {
            ownerName = 'Journal Owner';
          }
        } else {
          ownerName = 'Journal Owner';
        }
      }

      if (user == null) {
        requestStatus = '';
      } else if (user.uid == ownerId) {
        requestStatus = 'owner';
      } else if (collaboratorIds.contains(user.uid)) {
        requestStatus = 'accepted';
      } else {
        await checkRequestStatus(user.uid);
      }

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error loading journal: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // CHECK REQUEST STATUS
  // =========================================================

  Future<void> checkRequestStatus(
    String senderId,
  ) async {
    if (ownerId.isEmpty) {
      requestStatus = '';
      return;
    }

    try {
      final result = await firestore
          .collection('collaborationRequests')
          .where(
            'journalId',
            isEqualTo: widget.journalId,
          )
          .where(
            'senderId',
            isEqualTo: senderId,
          )
          .where(
            'receiverId',
            isEqualTo: ownerId,
          )
          .get();

      if (result.docs.isEmpty) {
        requestStatus = '';
        return;
      }

      final docs = [...result.docs];

      docs.sort((a, b) {
        final aTime = a.data()['createdAt'];
        final bTime = b.data()['createdAt'];

        if (aTime is Timestamp &&
            bTime is Timestamp) {
          return bTime.compareTo(aTime);
        }

        if (aTime is Timestamp) return -1;
        if (bTime is Timestamp) return 1;

        return 0;
      });

      final status =
          docs.first
                  .data()['status']
                  ?.toString()
                  .trim() ??
              '';

      requestStatus = status;
    } catch (_) {
      requestStatus = '';
    }
  }

  // =========================================================
  // OPEN COLLABORATORS
  // =========================================================

  Future<void> openCollaborators() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CollaborationDetailsPage(
          journalId: widget.journalId,
          title: journalTitle.isEmpty
              ? widget.title
              : journalTitle,
          ownerId: ownerId,
          ownerName: ownerName.isEmpty
              ? widget.name
              : ownerName,
          collaborators:
              List<String>.from(
            collaboratorIds,
          ),
        ),
      ),
    );

    if (!mounted) return;

    await loadJournalData();
  }

  // =========================================================
  // SEND COLLABORATION REQUEST
  // =========================================================

  Future<void> sendCollaborationRequest() async {
    final user = currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first.'),
        ),
      );
      return;
    }

    if (ownerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Journal owner not found.',
          ),
        ),
      );
      return;
    }

    if (user.uid == ownerId) {
      return;
    }

    if (requestSending) return;

    setState(() {
      requestSending = true;
    });

    try {
      final journalDoc = await firestore
          .collection('journals')
          .doc(widget.journalId)
          .get();

      if (!journalDoc.exists) {
        throw Exception(
          'Journal not found.',
        );
      }

      final data = journalDoc.data() ?? {};

      final latestOwnerId =
          data['userId']?.toString().trim() ??
              ownerId;

      if (latestOwnerId.isEmpty) {
        throw Exception(
          'Journal owner not found.',
        );
      }

      ownerId = latestOwnerId;

      final dynamic collaboratorsData =
          data['collaborators'];

      final List<String>
          currentCollaborators =
          collaboratorsData is List
              ? collaboratorsData
                  .map(
                    (id) =>
                        id.toString().trim(),
                  )
                  .where(
                    (id) => id.isNotEmpty,
                  )
                  .toSet()
                  .toList()
              : <String>[];

      currentCollaborators.remove(ownerId);

      if (currentCollaborators
          .contains(user.uid)) {
        if (!mounted) return;

        setState(() {
          collaboratorIds =
              currentCollaborators;
          requestStatus = 'accepted';
          requestSending = false;
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'You are already a collaborator.',
            ),
          ),
        );

        return;
      }

      final existingPending = await firestore
          .collection('collaborationRequests')
          .where(
            'journalId',
            isEqualTo: widget.journalId,
          )
          .where(
            'senderId',
            isEqualTo: user.uid,
          )
          .where(
            'receiverId',
            isEqualTo: ownerId,
          )
          .where(
            'status',
            isEqualTo: 'pending',
          )
          .limit(1)
          .get();

      if (existingPending.docs.isNotEmpty) {
        if (!mounted) return;

        setState(() {
          requestStatus = 'pending';
          requestSending = false;
        });

        ScaffoldMessenger.of(context)
            .showSnackBar(
          const SnackBar(
            content: Text(
              'Collaboration request is already pending.',
            ),
          ),
        );

        return;
      }

      String senderName = 'User';

      final senderDoc = await firestore
          .collection('users')
          .doc(user.uid)
          .get();

      if (senderDoc.exists) {
        final senderData =
            senderDoc.data() ?? {};

        final fetchedName =
            senderData['name']
                    ?.toString()
                    .trim() ??
                '';

        if (fetchedName.isNotEmpty) {
          senderName = fetchedName;
        }
      }

      String receiverName =
          ownerName.isEmpty
              ? widget.name
              : ownerName;

      if (receiverName.trim().isEmpty) {
        receiverName = 'Journal Owner';
      }

      await firestore
          .collection('collaborationRequests')
          .add({
        'journalId': widget.journalId,
        'journalTitle': journalTitle.isEmpty
            ? widget.title
            : journalTitle,
        'senderId': user.uid,
        'senderName': senderName,
        'receiverId': ownerId,
        'receiverName': receiverName,
        'status': 'pending',
        'createdAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        requestStatus = 'pending';
        requestSending = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Request sent to $receiverName.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        requestSending = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Error sending request: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // EDIT JOURNAL
  // =========================================================

  Future<void> editJournal() async {
    if (requestStatus != 'owner' &&
        requestStatus != 'accepted') {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddJournalPage(
          oldId: widget.journalId,
          oldTitle: journalTitle.isEmpty
              ? widget.title
              : journalTitle,
          oldDescription:
              journalDescription.isEmpty
                  ? widget.description
                  : journalDescription,
          oldDate: journalDate.isEmpty
              ? widget.date
              : journalDate,
        ),
      ),
    );

    if (!mounted) return;

    await loadJournalData();
  }

  // =========================================================
  // DELETE JOURNAL
  // =========================================================

  Future<void> deleteJournal() async {
    if (requestStatus != 'owner') {
      return;
    }

    if (deletingJournal) {
      return;
    }

    final bool? confirm =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark =
            Theme.of(dialogContext)
                .brightness ==
                Brightness.dark;

        final dialogBackground = isDark
            ? AppColors.inputBackgroundDark
            : AppColors.inputBackground;

        final dialogText = isDark
            ? AppColors.mainTextDark
            : AppColors.mainText;

        final dialogSecondary = isDark
            ? AppColors.secondaryTextDark
            : AppColors.secondaryText;

        return AlertDialog(
          backgroundColor:
              dialogBackground,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(22),
          ),
          title: Text(
            'Delete Journal',
            style: TextStyle(
              fontWeight:
                  FontWeight.w700,
              color: dialogText,
            ),
          ),
          content: Text(
            'Are you sure you want to delete this journal? '
            'This action cannot be undone.',
            style: TextStyle(
              color: dialogSecondary,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: dialogSecondary,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.redAccent,
                foregroundColor:
                    Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    12,
                  ),
                ),
              ),
              child: const Text(
                'Delete',
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) {
      return;
    }

    if (!mounted) return;

    setState(() {
      deletingJournal = true;
    });

    try {
      await firestore
          .collection('journals')
          .doc(widget.journalId)
          .delete();

      final requests = await firestore
          .collection('collaborationRequests')
          .where(
            'journalId',
            isEqualTo: widget.journalId,
          )
          .get();

      for (final doc in requests.docs) {
        await doc.reference.delete();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Journal deleted successfully',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        deletingJournal = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Error deleting journal: $e',
          ),
          backgroundColor:
              Colors.redAccent,
        ),
      );
    }
  }

  // =========================================================
  // COLORS
  // =========================================================

  Color get backgroundColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.backgroundDark
        : AppColors.background;
  }

  Color get cardColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;
  }

  Color get textColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.mainTextDark
        : AppColors.mainText;
  }

  Color get secondaryColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;
  }

  Color get borderColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.borderDark
        : AppColors.border;
  }

  Color get primaryColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.accent
        : AppColors.primary;
  }

  Color get softAccentColor {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    return isDark
        ? AppColors.borderDark
        : AppColors.softAccent;
  }

  // =========================================================
  // STATUS CHIP
  // =========================================================

  Widget statusChip() {
    String label = '';
    IconData icon =
        Icons.info_outline;

    if (requestStatus == 'owner') {
      label = 'Owner';
      icon =
          Icons.verified_outlined;
    } else if (requestStatus ==
        'accepted') {
      label = 'Collaborator';
      icon = Icons.group_outlined;
    } else if (requestStatus ==
        'pending') {
      label = 'Pending';
      icon = Icons.schedule_outlined;
    } else if (requestStatus ==
        'rejected') {
      label = 'Rejected';
      icon = Icons.close_outlined;
    }

    if (label.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: softAccentColor,
        borderRadius:
            BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: primaryColor,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight:
                  FontWeight.w700,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // COLLABORATION SECTION
  // =========================================================

  Widget collaborationSection() {
    if (requestStatus == 'owner') {
      return Column(
        children: [
          _statusContainer(
            icon:
                Icons.verified_outlined,
            text: 'You are the owner',
          ),
          const SizedBox(height: 12),
          _primaryButton(
            icon: Icons.edit_outlined,
            text: 'Edit Journal',
            onPressed:
                deletingJournal
                    ? null
                    : editJournal,
          ),
          const SizedBox(height: 10),
          _deleteButton(),
        ],
      );
    }

    if (requestStatus == 'accepted') {
      return Column(
        children: [
          _statusContainer(
            icon: Icons.group_outlined,
            text:
                'You are a collaborator',
          ),
          const SizedBox(height: 12),
          _primaryButton(
            icon: Icons.edit_outlined,
            text: 'Edit Journal',
            onPressed: editJournal,
          ),
        ],
      );
    }

    if (requestStatus == 'pending') {
      return _statusContainer(
        icon:
            Icons.schedule_outlined,
        text:
            'Collaboration request pending',
      );
    }

    if (requestStatus == 'rejected') {
      return Column(
        children: [
          _rejectedContainer(),
          const SizedBox(height: 12),
          _primaryButton(
            icon:
                Icons.refresh_rounded,
            text: 'Request Again',
            onPressed: requestSending
                ? null
                : sendCollaborationRequest,
          ),
        ],
      );
    }

    return _primaryButton(
      icon: requestSending
          ? Icons.hourglass_empty_rounded
          : Icons.group_add_outlined,
      text: requestSending
          ? 'Sending...'
          : 'Request Collaboration',
      onPressed: requestSending
          ? null
          : sendCollaborationRequest,
    );
  }

  // =========================================================
  // STATUS CONTAINER
  // =========================================================

  Widget _statusContainer({
    required IconData icon,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: softAccentColor,
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius:
                  BorderRadius.circular(
                11,
              ),
            ),
            child: Icon(
              icon,
              color: primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight:
                    FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // REJECTED CONTAINER
  // =========================================================

  Widget _rejectedContainer() {
    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: Colors.redAccent
            .withOpacity(0.08),
        borderRadius:
            BorderRadius.circular(16),
        border: Border.all(
          color: Colors.redAccent
              .withOpacity(0.20),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.redAccent
                  .withOpacity(0.10),
              borderRadius:
                  BorderRadius.circular(
                11,
              ),
            ),
            child: const Icon(
              Icons.close_outlined,
              color: Colors.redAccent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your previous request was rejected.',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight:
                    FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // PRIMARY BUTTON
  // =========================================================

  Widget _primaryButton({
    required IconData icon,
    required String text,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          size: 19,
        ),
        label: Text(
          text,
          style: const TextStyle(
            fontWeight:
                FontWeight.w700,
          ),
        ),
        style:
            ElevatedButton.styleFrom(
          backgroundColor:
              primaryColor,
          foregroundColor:
              Colors.white,
          disabledBackgroundColor:
              primaryColor
                  .withOpacity(0.45),
          disabledForegroundColor:
              Colors.white70,
          elevation: 0,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              15,
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // DELETE BUTTON
  // =========================================================

  Widget _deleteButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: deletingJournal
            ? null
            : deleteJournal,
        icon: deletingJournal
            ? const SizedBox(
                width: 18,
                height: 18,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                  color:
                      Colors.redAccent,
                ),
              )
            : const Icon(
                Icons
                    .delete_outline_rounded,
                size: 20,
              ),
        label: Text(
          deletingJournal
              ? 'Deleting...'
              : 'Delete Journal',
          style: const TextStyle(
            fontWeight:
                FontWeight.w700,
          ),
        ),
        style:
            OutlinedButton.styleFrom(
          foregroundColor:
              Colors.redAccent,
          disabledForegroundColor:
              Colors.redAccent
                  .withOpacity(0.45),
          side: BorderSide(
            color: Colors.redAccent
                .withOpacity(0.55),
          ),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(
              15,
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // OWNER CARD
  // =========================================================

  Widget ownerCard() {
    final displayOwner =
        ownerName.isEmpty
            ? widget.name
            : ownerName;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: ownerId.isEmpty
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        UserProfilePage(
                      userId: ownerId,
                      userName:
                          displayOwner,
                    ),
                  ),
                );
              },
        borderRadius:
            BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding:
              const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius:
                BorderRadius.circular(20),
            border: Border.all(
              color: borderColor,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration:
                    BoxDecoration(
                  color:
                      softAccentColor,
                  shape:
                      BoxShape.circle,
                ),
                child: Icon(
                  Icons
                      .person_outline_rounded,
                  color:
                      primaryColor,
                  size: 25,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'JOURNAL OWNER',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight:
                            FontWeight.w700,
                        letterSpacing: 1.4,
                        color:
                            secondaryColor,
                      ),
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      displayOwner.isEmpty
                          ? 'Journal Owner'
                          : displayOwner,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),

              // Right arrow shows that
              // owner profile is clickable.
              if (ownerId.isNotEmpty)
                Icon(
                  Icons
                      .chevron_right_rounded,
                  size: 23,
                  color:
                      secondaryColor,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // COLLABORATORS CARD
  // =========================================================

  Widget collaboratorsCard() {
    final count =
        collaboratorIds.length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: openCollaborators,
        borderRadius:
            BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding:
              const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius:
                BorderRadius.circular(20),
            border: Border.all(
              color: borderColor,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration:
                    BoxDecoration(
                  color:
                      softAccentColor,
                  borderRadius:
                      BorderRadius.circular(
                    14,
                  ),
                ),
                child: Icon(
                  Icons.groups_outlined,
                  color:
                      primaryColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      'COLLABORATORS',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight:
                            FontWeight.w700,
                        letterSpacing: 1.4,
                        color:
                            secondaryColor,
                      ),
                    ),
                    const SizedBox(
                      height: 4,
                    ),
                    Text(
                      count == 0
                          ? 'No collaborators yet'
                          : '$count ${count == 1 ? 'collaborator' : 'collaborators'}',
                      style: TextStyle(
                        fontSize: 13,
                        color:
                            secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons
                    .arrow_forward_ios_rounded,
                size: 15,
                color:
                    secondaryColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // JOURNAL HEADER CARD
  // =========================================================

  Widget journalHeaderCard() {
    final displayTitle =
        journalTitle.isEmpty
            ? widget.title
            : journalTitle;

    final displayDate =
        journalDate.isEmpty
            ? widget.date
            : journalDate;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(26),
        border: Border.all(
          color: borderColor,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withOpacity(
              Theme.of(context)
                      .brightness ==
                  Brightness.dark
                  ? 0
                  : 0.035,
            ),
            blurRadius: 18,
            offset:
                const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment:
                CrossAxisAlignment
                    .start,
            children: [
              Expanded(
                child: Text(
                  'JOURNAL',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w700,
                    letterSpacing: 2,
                    color:
                        secondaryColor,
                  ),
                ),
              ),
              statusChip(),
            ],
          ),
          const SizedBox(
            height: 15,
          ),
          Text(
            displayTitle.isEmpty
                ? 'Untitled Journal'
                : displayTitle,
            style: TextStyle(
              fontSize: 28,
              height: 1.18,
              fontWeight:
                  FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(
            height: 13,
          ),
          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 7,
            ),
            decoration:
                BoxDecoration(
              color:
                  softAccentColor,
              borderRadius:
                  BorderRadius.circular(
                10,
              ),
            ),
            child: Row(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                Icon(
                  Icons
                      .calendar_today_outlined,
                  size: 13,
                  color:
                      primaryColor,
                ),
                const SizedBox(
                  width: 6,
                ),
                Text(
                  displayDate.isEmpty
                      ? 'No date'
                      : displayDate,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        secondaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // DESCRIPTION CARD
  // =========================================================

  Widget descriptionCard() {
    final displayDescription =
        journalDescription.isEmpty
            ? widget.description
            : journalDescription;

    return Container(
      width: double.infinity,
      padding:
          const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(22),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration:
                    BoxDecoration(
                  color:
                      softAccentColor,
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
                child: Icon(
                  Icons
                      .edit_note_rounded,
                  color:
                      primaryColor,
                  size: 19,
                ),
              ),
              const SizedBox(
                width: 10,
              ),
              Text(
                'Journal Entry',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight:
                      FontWeight.w700,
                  color: textColor,
                ),
              ),
            ],
          ),
          const SizedBox(
            height: 17,
          ),
          if (displayDescription
              .isEmpty)
            Text(
              'No description available.',
              style: TextStyle(
                fontSize: 14,
                height: 1.7,
                color:
                    secondaryColor,
              ),
            )
          else
            IgnorePointer(
              child: QuillEditor(
                controller:
                    detailQuillController,
                focusNode:
                    detailFocusNode,
                scrollController:
                    detailScrollController,
                config:
                    const QuillEditorConfig(
                  padding:
                      EdgeInsets.zero,
                  scrollable: false,
                  expands: false,
                  showCursor: false,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // =================================================
            // TOP HEADER
            // =================================================

            Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                20,
                12,
                20,
                8,
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.pop(
                        context,
                      );
                    },
                    borderRadius:
                        BorderRadius.circular(
                      14,
                    ),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration:
                          BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                        border:
                            Border.all(
                          color:
                              borderColor,
                        ),
                      ),
                      child: Icon(
                        Icons
                            .arrow_back_rounded,
                        color:
                            textColor,
                        size: 21,
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 14,
                  ),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Text(
                          'WRITER SPACE',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight:
                                FontWeight.w700,
                            letterSpacing: 2,
                            color:
                                secondaryColor,
                          ),
                        ),
                        const SizedBox(
                          height: 3,
                        ),
                        Text(
                          'Journal Details',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight:
                                FontWeight.w700,
                            color:
                                textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // =================================================
            // CONTENT
            // =================================================

            Expanded(
              child: isLoading
                  ? Center(
                      child:
                          CircularProgressIndicator(
                        color:
                            primaryColor,
                      ),
                    )
                  : SingleChildScrollView(
                      padding:
                          const EdgeInsets
                              .fromLTRB(
                        20,
                        12,
                        20,
                        35,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          // JOURNAL HEADER
                          journalHeaderCard(),

                          const SizedBox(
                            height: 15,
                          ),

                          // DESCRIPTION
                          descriptionCard(),

                          const SizedBox(
                            height: 15,
                          ),

                          // OWNER
                          ownerCard(),

                          const SizedBox(
                            height: 12,
                          ),

                          // COLLABORATORS
                          collaboratorsCard(),

                          const SizedBox(
                            height: 27,
                          ),

                          // COLLABORATION HEADING
                          Text(
                            'Collaboration',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight:
                                  FontWeight.w700,
                              color:
                                  textColor,
                            ),
                          ),

                          const SizedBox(
                            height: 6,
                          ),

                          Text(
                            requestStatus ==
                                    'owner'
                                ? 'Manage your journal and its collaborators.'
                                : requestStatus ==
                                        'accepted'
                                    ? 'You can edit this journal as a collaborator.'
                                    : 'Want to write together? Send a collaboration request to the owner.',
                            style:
                                TextStyle(
                              fontSize:
                                  12.5,
                              height: 1.5,
                              color:
                                  secondaryColor,
                            ),
                          ),

                          const SizedBox(
                            height: 15,
                          ),

                          // COLLABORATION ACTIONS
                          collaborationSection(),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}