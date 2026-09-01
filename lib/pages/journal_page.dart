import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_journal_page.dart';
import 'journal_detail_page.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final FirebaseFirestore firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth auth =
      FirebaseAuth.instance;

  User? get currentUser => auth.currentUser;

  // =========================================================
  // JOURNALS STREAM
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getJournals() {
    return firestore
        .collection('journals')
        .orderBy('date', descending: true)
        .snapshots();
  }

  // =========================================================
  // COLLABORATION REQUESTS STREAM
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getCollaborationRequests() {
    final user = currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return firestore
        .collection('collaborationRequests')
        .where(
          'receiverId',
          isEqualTo: user.uid,
        )
        .where(
          'status',
          isEqualTo: 'pending',
        )
        .snapshots();
  }

  // =========================================================
  // USER NAME
  // =========================================================

  Future<String> getUserName(String userId) async {
    if (userId.isEmpty) {
      return 'Unknown User';
    }

    try {
      final doc =
          await firestore.collection('users').doc(userId).get();

      if (!doc.exists) {
        return 'Unknown User';
      }

      final data = doc.data() ?? {};

      final name =
          data['name']?.toString().trim() ?? '';

      return name.isEmpty ? 'Unknown User' : name;
    } catch (_) {
      return 'Unknown User';
    }
  }

  // =========================================================
  // DATE FORMAT
  // =========================================================

  String formatDate(dynamic rawDate) {
    if (rawDate is Timestamp) {
      final date = rawDate.toDate();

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

      return '${date.day} ${months[date.month - 1]} ${date.year}';
    }

    return rawDate?.toString() ?? '';
  }

  // =========================================================
  // ADD JOURNAL
  // =========================================================

  Future<void> addJournal() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const AddJournalPage(),
      ),
    );

    if (!mounted) return;

    setState(() {});
  }

  // =========================================================
  // EDIT JOURNAL
  // =========================================================

  Future<void> editJournal(
    String journalId,
    Map<String, dynamic> journal,
  ) async {
    final title =
        journal['title']?.toString() ?? '';

    final description =
        journal['description']?.toString() ?? '';

    final date =
        formatDate(journal['date']);

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddJournalPage(
          oldId: journalId,
          oldTitle: title,
          oldDescription: description,
          oldDate: date,
        ),
      ),
    );

    if (!mounted) return;

    setState(() {});
  }

  // =========================================================
  // DELETE JOURNAL
  // =========================================================

  Future<void> deleteJournal(
    String journalId,
    String title,
  ) async {
    final confirmed =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(20),
          ),
          title: const Text(
            'Delete Journal?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF26352C),
            ),
          ),
          content: Text(
            title.isEmpty
                ? 'Are you sure you want to delete this journal?'
                : 'Are you sure you want to delete "$title"?',
            style: const TextStyle(
              color: Color(0xFF657068),
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Color(0xFF657068),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFFB54848),
                foregroundColor:
                    Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),
              ),
              child:
                  const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await firestore
          .collection('journals')
          .doc(journalId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Journal deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Error deleting journal: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // OPEN JOURNAL DETAIL
  // =========================================================

  void openJournalDetail(
    String journalId,
    Map<String, dynamic> journal,
    String userName,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            JournalDetailPage(
          journalId: journalId,
          name: userName,
          title:
              journal['title']?.toString() ??
                  '',
          description:
              journal['description']
                      ?.toString() ??
                  '',
          date:
              formatDate(journal['date']),
        ),
      ),
    );
  }

  // =========================================================
  // ACCEPT COLLABORATION REQUEST
  // =========================================================

  Future<void> acceptRequest(
    String requestId,
    Map<String, dynamic> request,
  ) async {
    final journalId =
        request['journalId']?.toString() ?? '';

    final senderId =
        request['senderId']?.toString() ?? '';

    if (journalId.isEmpty ||
        senderId.isEmpty) {
      return;
    }

    try {
      final journalRef = firestore
          .collection('journals')
          .doc(journalId);

      final journalDoc =
          await journalRef.get();

      if (!journalDoc.exists) {
        throw Exception(
          'Journal not found.',
        );
      }

      // Add sender to collaborators
      await journalRef.update({
        'collaborators':
            FieldValue.arrayUnion([
          senderId,
        ]),
      });

      // Update request
      await firestore
          .collection(
            'collaborationRequests',
          )
          .doc(requestId)
          .update({
        'status': 'accepted',
        'respondedAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          backgroundColor:
              Color(0xFF176B3A),
          content: Text(
            'Collaboration request accepted.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Error accepting request: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // REJECT COLLABORATION REQUEST
  // =========================================================

  Future<void> rejectRequest(
    String requestId,
  ) async {
    try {
      await firestore
          .collection(
            'collaborationRequests',
          )
          .doc(requestId)
          .update({
        'status': 'rejected',
        'respondedAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Collaboration request rejected.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Error rejecting request: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // OPTIONS MENU
  // =========================================================

  void showJournalOptions(
    String journalId,
    Map<String, dynamic> journal,
    bool isOwner,
  ) {
    if (!isOwner) return;

    final title =
        journal['title']?.toString() ?? '';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape:
          const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              15,
              20,
              20,
            ),
            child: Column(
              mainAxisSize:
                  MainAxisSize.min,
              children: [
                Container(
                  width: 45,
                  height: 5,
                  decoration:
                      BoxDecoration(
                    color:
                        const Color(
                      0xFFD9E0DA,
                    ),
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                ),

                const SizedBox(
                  height: 20,
                ),

                Row(
                  children: [
                    Container(
                      height: 45,
                      width: 45,
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFE8F3E9,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          13,
                        ),
                      ),
                      child: const Icon(
                        Icons
                            .menu_book_outlined,
                        color:
                            Color(0xFF176B3A),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Expanded(
                      child: Text(
                        title.isEmpty
                            ? 'Untitled Journal'
                            : title,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 16,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              Color(0xFF26352C),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 15,
                ),

                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: Container(
                    height: 42,
                    width: 42,
                    decoration:
                        BoxDecoration(
                      color:
                          const Color(
                        0xFFE8F3E9,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                    child: const Icon(
                      Icons
                          .edit_outlined,
                      color:
                          Color(0xFF176B3A),
                    ),
                  ),
                  title: const Text(
                    'Edit Journal',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w600,
                      color:
                          Color(0xFF26352C),
                    ),
                  ),
                  subtitle:
                      const Text(
                    'Make changes to this journal',
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          Color(0xFF7A857D),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(
                      context,
                    );

                    editJournal(
                      journalId,
                      journal,
                    );
                  },
                ),

                ListTile(
                  contentPadding:
                      EdgeInsets.zero,
                  leading: Container(
                    height: 42,
                    width: 42,
                    decoration:
                        BoxDecoration(
                      color:
                          const Color(
                        0xFFF8EAEA,
                      ),
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                    child: const Icon(
                      Icons
                          .delete_outline,
                      color:
                          Color(0xFFB54848),
                    ),
                  ),
                  title: const Text(
                    'Delete Journal',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.w600,
                      color:
                          Color(0xFFB54848),
                    ),
                  ),
                  subtitle:
                      const Text(
                    'Permanently remove this journal',
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          Color(0xFF7A857D),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(
                      context,
                    );

                    deleteJournal(
                      journalId,
                      title,
                    );
                  },
                ),

                const SizedBox(
                  height: 5,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =========================================================
  // REQUEST CARD
  // =========================================================

  Widget requestCard(
    String requestId,
    Map<String, dynamic> request,
  ) {
    final senderName =
        request['senderName']
                ?.toString()
                .trim() ??
            'Someone';

    final journalTitle =
        request['journalTitle']
                ?.toString()
                .trim() ??
            'Journal';

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 14,
      ),
      padding:
          const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(20),
        border: Border.all(
          color:
              const Color(0xFFD9E9DC),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withOpacity(0.025),
            blurRadius: 10,
            offset:
                const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          // ===============================================
          // REQUEST HEADER
          // ===============================================

          Row(
            children: [
              Container(
                height: 45,
                width: 45,
                decoration:
                    BoxDecoration(
                  color:
                      const Color(
                    0xFFE7F2E7,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    13,
                  ),
                ),
                child: const Icon(
                  Icons
                      .person_add_alt_1_outlined,
                  color:
                      Color(0xFF176B3A),
                  size: 22,
                ),
              ),

              const SizedBox(
                width: 11,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Text(
                      senderName,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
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
                      height: 3,
                    ),

                    const Text(
                      'Wants to collaborate with you',
                      style:
                          TextStyle(
                        fontSize: 10,
                        color:
                            Color(
                          0xFF7A857D,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration:
                    BoxDecoration(
                  color:
                      const Color(
                    0xFFFFF4D9,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    8,
                  ),
                ),
                child: const Text(
                  'Pending',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        Color(0xFF8A6A1F),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 13,
          ),

          // ===============================================
          // JOURNAL
          // ===============================================

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.all(
              12,
            ),
            decoration:
                BoxDecoration(
              color:
                  const Color(
                0xFFF5F8F4,
              ),
              borderRadius:
                  BorderRadius.circular(
                12,
              ),
            ),
            child: Row(
              children: [
                Container(
                  height: 36,
                  width: 36,
                  decoration:
                      BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius
                            .circular(
                      10,
                    ),
                  ),
                  child: const Icon(
                    Icons
                        .menu_book_outlined,
                    color:
                        Color(0xFF176B3A),
                    size: 19,
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment
                            .start,
                    children: [
                      const Text(
                        'Journal',
                        style:
                            TextStyle(
                          fontSize: 9,
                          color:
                              Color(
                            0xFF7A857D,
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 2,
                      ),

                      Text(
                        journalTitle,
                        maxLines: 1,
                        overflow:
                            TextOverflow
                                .ellipsis,
                        style:
                            const TextStyle(
                          fontSize: 12,
                          fontWeight:
                              FontWeight.bold,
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
          ),

          const SizedBox(
            height: 13,
          ),

          // ===============================================
          // INFO
          // ===============================================

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline,
                size: 16,
                color:
                    Color(0xFF176B3A),
              ),

              const SizedBox(
                width: 7,
              ),

              Expanded(
                child: Text(
                  '$senderName will be able to edit this journal after you accept.',
                  style:
                      const TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color:
                        Color(0xFF657068),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 14,
          ),

          // ===============================================
          // BUTTONS
          // ===============================================

          Row(
            children: [
              Expanded(
                child:
                    OutlinedButton(
                  onPressed: () {
                    rejectRequest(
                      requestId,
                    );
                  },
                  style:
                      OutlinedButton
                          .styleFrom(
                    foregroundColor:
                        const Color(
                      0xFFB54848,
                    ),
                    side:
                        const BorderSide(
                      color:
                          Color(
                        0xFFE0B4B4,
                      ),
                    ),
                    padding:
                        const EdgeInsets
                            .symmetric(
                      vertical: 11,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius
                              .circular(
                        11,
                      ),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .center,
                    children: [
                      Icon(
                        Icons.close,
                        size: 16,
                      ),
                      SizedBox(
                        width: 5,
                      ),
                      Text(
                        'Reject',
                        style:
                            TextStyle(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              Expanded(
                child:
                    ElevatedButton(
                  onPressed: () {
                    acceptRequest(
                      requestId,
                      request,
                    );
                  },
                  style:
                      ElevatedButton
                          .styleFrom(
                    backgroundColor:
                        const Color(
                      0xFF176B3A,
                    ),
                    foregroundColor:
                        Colors.white,
                    elevation: 0,
                    padding:
                        const EdgeInsets
                            .symmetric(
                      vertical: 11,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius
                              .circular(
                        11,
                      ),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment:
                        MainAxisAlignment
                            .center,
                    children: [
                      Icon(
                        Icons.check,
                        size: 16,
                      ),
                      SizedBox(
                        width: 5,
                      ),
                      Text(
                        'Accept',
                        style:
                            TextStyle(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================================================
  // JOURNAL CARD
  // =========================================================

  Widget journalCard({
    required String journalId,
    required Map<String, dynamic> journal,
    required String userName,
    required bool isOwner,
    required bool isCollaborator,
  }) {
    final title =
        journal['title']
                ?.toString()
                .trim() ??
            '';

    final description =
        journal['description']
                ?.toString()
                .trim() ??
            '';

    final date =
        formatDate(journal['date']);

    String preview =
        description
            .replaceAll('\n', ' ')
            .trim();

    if (preview.isEmpty) {
      preview = 'No description';
    }

    final rawCollaborators =
        journal['collaborators'];

    int collaboratorCount = 0;

    if (rawCollaborators is List) {
      collaboratorCount =
          rawCollaborators
              .map(
                (e) => e.toString(),
              )
              .where(
                (id) =>
                    id.isNotEmpty,
              )
              .toSet()
              .length;
    }

    return Container(
      width: double.infinity,
      margin:
          const EdgeInsets.only(
        bottom: 15,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
        border: Border.all(
          color:
              const Color(0xFFE2EAE3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black
                .withOpacity(0.035),
            blurRadius: 10,
            offset:
                const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            openJournalDetail(
              journalId,
              journal,
              userName,
            );
          },
          borderRadius:
              BorderRadius.circular(
            20,
          ),
          child: Padding(
            padding:
                const EdgeInsets.all(
              17,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,
              children: [
                // ===========================================
                // TOP ROW
                // ===========================================

                Row(
                  children: [
                    Container(
                      height: 42,
                      width: 42,
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFE7F2E7,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          13,
                        ),
                      ),
                      child: Icon(
                        isCollaborator
                            ? Icons
                                .groups_outlined
                            : Icons
                                .person_outline,
                        color:
                            const Color(
                          0xFF176B3A,
                        ),
                        size: 22,
                      ),
                    ),

                    const SizedBox(
                      width: 10,
                    ),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Text(
                            isCollaborator
                                ? 'Shared Journal'
                                : 'My Journal',
                            style:
                                const TextStyle(
                              fontSize: 10,
                              fontWeight:
                                  FontWeight
                                      .w600,
                              color:
                                  Color(
                                0xFF176B3A,
                              ),
                            ),
                          ),

                          const SizedBox(
                            height: 3,
                          ),

                          Text(
                            userName,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                const TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  FontWeight
                                      .bold,
                              color:
                                  Color(
                                0xFF26352C,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Text(
                      date,
                      style:
                          const TextStyle(
                        fontSize: 10,
                        color:
                            Color(
                          0xFF7A857D,
                        ),
                      ),
                    ),

                    if (isOwner) ...[
                      const SizedBox(
                        width: 3,
                      ),
                      IconButton(
                        onPressed: () {
                          showJournalOptions(
                            journalId,
                            journal,
                            isOwner,
                          );
                        },
                        padding:
                            EdgeInsets.zero,
                        constraints:
                            const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        icon:
                            const Icon(
                          Icons.more_vert,
                          size: 21,
                          color:
                              Color(
                            0xFF7A857D,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(
                  height: 15,
                ),

                // ===========================================
                // TITLE
                // ===========================================

                Text(
                  title.isEmpty
                      ? 'Untitled Journal'
                      : title,
                  maxLines: 1,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        Color(0xFF26352C),
                  ),
                ),

                const SizedBox(
                  height: 7,
                ),

                // ===========================================
                // DESCRIPTION
                // ===========================================

                Text(
                  preview,
                  maxLines: 2,
                  overflow:
                      TextOverflow.ellipsis,
                  style:
                      const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color:
                        Color(0xFF6F7972),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                const Divider(
                  height: 1,
                  color:
                      Color(0xFFE8ECE8),
                ),

                const SizedBox(
                  height: 10,
                ),

                // ===========================================
                // BOTTOM ROW
                // ===========================================

                Row(
                  children: [
                    if (isOwner)
                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 9,
                          vertical: 5,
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
                            8,
                          ),
                        ),
                        child:
                            const Row(
                          mainAxisSize:
                              MainAxisSize
                                  .min,
                          children: [
                            Icon(
                              Icons
                                  .verified_outlined,
                              size: 13,
                              color:
                                  Color(
                                0xFF176B3A,
                              ),
                            ),
                            SizedBox(
                              width: 4,
                            ),
                            Text(
                              'Owner',
                              style:
                                  TextStyle(
                                fontSize: 10,
                                fontWeight:
                                    FontWeight
                                        .w600,
                                color:
                                    Color(
                                  0xFF176B3A,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (isCollaborator)
                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 9,
                          vertical: 5,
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
                            8,
                          ),
                        ),
                        child:
                            const Row(
                          mainAxisSize:
                              MainAxisSize
                                  .min,
                          children: [
                            Icon(
                              Icons
                                  .group_outlined,
                              size: 13,
                              color:
                                  Color(
                                0xFF176B3A,
                              ),
                            ),
                            SizedBox(
                              width: 4,
                            ),
                            Text(
                              'Collaborator',
                              style:
                                  TextStyle(
                                fontSize: 10,
                                fontWeight:
                                    FontWeight
                                        .w600,
                                color:
                                    Color(
                                  0xFF176B3A,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (collaboratorCount >
                        0) ...[
                      const SizedBox(
                        width: 8,
                      ),
                      Container(
                        padding:
                            const EdgeInsets
                                .symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration:
                            BoxDecoration(
                          color:
                              const Color(
                            0xFFF5F8F4,
                          ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize:
                              MainAxisSize
                                  .min,
                          children: [
                            const Icon(
                              Icons
                                  .people_outline,
                              size: 13,
                              color:
                                  Color(
                                0xFF7A857D,
                              ),
                            ),
                            const SizedBox(
                              width: 4,
                            ),
                            Text(
                              '$collaboratorCount',
                              style:
                                  const TextStyle(
                                fontSize: 10,
                                fontWeight:
                                    FontWeight
                                        .w600,
                                color:
                                    Color(
                                  0xFF7A857D,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),

                    const Icon(
                      Icons.chevron_right,
                      size: 19,
                      color:
                          Color(0xFF176B3A),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget emptyState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 30,
          vertical: 55,
        ),
        child: Column(
          children: [
            Container(
              height: 85,
              width: 85,
              decoration:
                  const BoxDecoration(
                color:
                    Color(0xFFE7F2E7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons
                    .menu_book_outlined,
                size: 40,
                color:
                    Color(0xFF176B3A),
              ),
            ),

            const SizedBox(
              height: 18,
            ),

            const Text(
              'No journals yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.bold,
                color:
                    Color(0xFF26352C),
              ),
            ),

            const SizedBox(
              height: 8,
            ),

            const Text(
              'Start writing your thoughts, memories '
              'and experiences.',
              textAlign:
                  TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color:
                    Color(0xFF7A857D),
              ),
            ),

            const SizedBox(
              height: 20,
            ),

            ElevatedButton.icon(
              onPressed: addJournal,
              icon: const Icon(
                Icons.add,
                size: 20,
              ),
              label: const Text(
                'Create Journal',
              ),
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    const Color(
                  0xFF176B3A,
                ),
                foregroundColor:
                    Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 20,
                  vertical: 13,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                    13,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final user = currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor:
            const Color(0xFFF5F8F4),
        body: const Center(
          child: Text(
            'Please login first.',
            style: TextStyle(
              color:
                  Color(0xFF26352C),
            ),
          ),
        ),
      );
    }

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

        title: const Text(
          'My Journals',
          style: TextStyle(
            color:
                Color(0xFF26352C),
            fontWeight:
                FontWeight.bold,
            fontSize: 22,
          ),
        ),

        actions: [
          Padding(
            padding:
                const EdgeInsets.only(
              right: 15,
            ),
            child: Container(
              height: 42,
              width: 42,
              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFF176B3A,
                ),
                borderRadius:
                    BorderRadius.circular(
                  13,
                ),
              ),
              child: IconButton(
                onPressed: addJournal,
                icon: const Icon(
                  Icons.add,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ),
          ),
        ],
      ),

      // =====================================================
      // BODY
      // =====================================================

      body: StreamBuilder<
          QuerySnapshot<
              Map<String, dynamic>>>(
        stream: getJournals(),

        builder:
            (context, journalSnapshot) {
          // =================================================
          // JOURNAL LOADING
          // =================================================

          if (journalSnapshot
                  .connectionState ==
              ConnectionState.waiting) {
            return const JournalPageShimmer();
          }

          // =================================================
          // JOURNAL ERROR
          // =================================================

          if (journalSnapshot
              .hasError) {
            return Center(
              child: Padding(
                padding:
                    const EdgeInsets.all(
                  25,
                ),
                child: Text(
                  'Unable to load journals.\n\n'
                  '${journalSnapshot.error}',
                  textAlign:
                      TextAlign.center,
                  style:
                      const TextStyle(
                    color:
                        Colors.redAccent,
                  ),
                ),
              ),
            );
          }

          final allDocuments =
              journalSnapshot.data?.docs ??
                  [];

          // =================================================
          // FILTER JOURNALS
          // =================================================

          final List<
                  QueryDocumentSnapshot<
                      Map<String, dynamic>>>
              documents = [];

          for (final document
              in allDocuments) {
            final data =
                document.data();

            final ownerId =
                data['userId']
                        ?.toString() ??
                    '';

            final rawCollaborators =
                data['collaborators'];

            final List<String>
                collaborators =
                rawCollaborators is List
                    ? rawCollaborators
                        .map(
                          (item) =>
                              item
                                  .toString()
                                  .trim(),
                        )
                        .where(
                          (id) =>
                              id.isNotEmpty,
                        )
                        .toSet()
                        .toList()
                    : <String>[];

            final isOwner =
                ownerId == user.uid;

            final isCollaborator =
                collaborators
                    .contains(user.uid);

            if (isOwner ||
                isCollaborator) {
              documents.add(
                document,
              );
            }
          }

          // =================================================
          // REQUEST + JOURNALS STREAM
          // =================================================

          return StreamBuilder<
              QuerySnapshot<
                  Map<String, dynamic>>>(
            stream:
                getCollaborationRequests(),

            builder:
                (context, requestSnapshot) {
              final requests =
                  requestSnapshot.data
                          ?.docs ??
                      [];

              return RefreshIndicator(
                color:
                    const Color(
                  0xFF176B3A,
                ),

                onRefresh: () async {
                  setState(() {});
                },

                child: ListView(
                  physics:
                      const AlwaysScrollableScrollPhysics(),

                  padding:
                      const EdgeInsets
                          .fromLTRB(
                    20,
                    8,
                    20,
                    100,
                  ),

                  children: [
                    // =========================================
                    // COLLABORATION REQUESTS
                    // =========================================

                    if (requests.isNotEmpty)
                      Container(
                        width:
                            double.infinity,
                        margin:
                            const EdgeInsets
                                .only(
                          bottom: 20,
                        ),
                        padding:
                            const EdgeInsets
                                .all(
                          15,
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
                            18,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  height: 40,
                                  width: 40,
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        Colors.white,
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      12,
                                    ),
                                  ),
                                  child:
                                      const Icon(
                                    Icons
                                        .group_outlined,
                                    color:
                                        Color(
                                      0xFF176B3A,
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                  width: 10,
                                ),

                                Expanded(
                                  child:
                                      Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,
                                    children: [
                                      const Text(
                                        'Collaboration Requests',
                                        style:
                                            TextStyle(
                                          fontSize:
                                              15,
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
                                        height: 3,
                                      ),

                                      Text(
                                        '${requests.length} pending ${requests.length == 1 ? 'request' : 'requests'}',
                                        style:
                                            const TextStyle(
                                          fontSize:
                                              10,
                                          color:
                                              Color(
                                            0xFF657068,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                Container(
                                  padding:
                                      const EdgeInsets
                                          .symmetric(
                                    horizontal:
                                        10,
                                    vertical:
                                        6,
                                  ),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        const Color(
                                      0xFF176B3A,
                                    ),
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      9,
                                    ),
                                  ),
                                  child:
                                      Text(
                                    '${requests.length}',
                                    style:
                                        const TextStyle(
                                      fontSize:
                                          12,
                                      fontWeight:
                                          FontWeight
                                              .bold,
                                      color:
                                          Colors
                                              .white,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(
                              height: 14,
                            ),

                            ...requests.map(
                              (document) {
                                return requestCard(
                                  document.id,
                                  document
                                      .data(),
                                );
                              },
                            ),
                          ],
                        ),
                      ),

                    // =========================================
                    // JOURNAL HEADER
                    // =========================================

                    if (documents.isNotEmpty)
                      Container(
                        width:
                            double.infinity,
                        padding:
                            const EdgeInsets
                                .all(
                          17,
                        ),
                        margin:
                            const EdgeInsets
                                .only(
                          bottom: 20,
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
                            18,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              height: 45,
                              width: 45,
                              decoration:
                                  BoxDecoration(
                                color:
                                    Colors.white,
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  13,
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
                                size: 24,
                              ),
                            ),

                            const SizedBox(
                              width: 12,
                            ),

                            Expanded(
                              child:
                                  Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  const Text(
                                    'Your Journal Space',
                                    style:
                                        TextStyle(
                                      fontSize:
                                          15,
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
                                    height: 3,
                                  ),

                                  Text(
                                    '${documents.length} ${documents.length == 1 ? 'journal' : 'journals'} available',
                                    style:
                                        const TextStyle(
                                      fontSize:
                                          11,
                                      color:
                                          Color(
                                        0xFF657068,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal:
                                    10,
                                vertical:
                                    7,
                              ),
                              decoration:
                                  BoxDecoration(
                                color:
                                    Colors.white,
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  10,
                                ),
                              ),
                              child:
                                  Text(
                                '${documents.length}',
                                style:
                                    const TextStyle(
                                  fontSize:
                                      15,
                                  fontWeight:
                                      FontWeight
                                          .bold,
                                  color:
                                      Color(
                                    0xFF176B3A,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // =========================================
                    // EMPTY JOURNALS
                    // =========================================

                    if (documents.isEmpty &&
                        requests.isEmpty)
                      emptyState(),

                    // =========================================
                    // JOURNAL LIST
                    // =========================================

                    ...documents.map(
                      (document) {
                        final journal =
                            document.data();

                        final ownerId =
                            journal['userId']
                                    ?.toString() ??
                                '';

                        final rawCollaborators =
                            journal[
                                'collaborators'];

                        final List<String>
                            collaborators =
                            rawCollaborators
                                    is List
                                ? rawCollaborators
                                    .map(
                                      (item) =>
                                          item
                                              .toString(),
                                    )
                                    .toList()
                                : [];

                        final isOwner =
                            ownerId ==
                                user.uid;

                        final isCollaborator =
                            collaborators
                                .contains(
                              user.uid,
                            );

                        return FutureBuilder<
                            String>(
                          future:
                              getUserName(
                            ownerId,
                          ),
                          builder: (
                            context,
                            userSnapshot,
                          ) {
                            final name =
                                userSnapshot
                                        .data ??
                                    'Loading...';

                            return journalCard(
                              journalId:
                                  document.id,
                              journal:
                                  journal,
                              userName:
                                  name,
                              isOwner:
                                  isOwner,
                              isCollaborator:
                                  isCollaborator,
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),

      // =====================================================
      // FLOATING ADD BUTTON
      // =====================================================

      floatingActionButton:
          FloatingActionButton(
        onPressed: addJournal,
        backgroundColor:
            const Color(0xFF176B3A),
        foregroundColor:
            Colors.white,
        elevation: 5,
        child: const Icon(
          Icons.add,
          size: 26,
        ),
      ),
    );
  }
}

// =============================================================
// JOURNAL PAGE SHIMMER
// =============================================================

class JournalPageShimmer
    extends StatelessWidget {
  const JournalPageShimmer({
    super.key,
  });

  Widget box({
    required double width,
    required double height,
    double radius = 8,
  }) {
    return Container(
      width: width,
      height: height,
      decoration:
          BoxDecoration(
        color:
            const Color(0xFFE2E8E3),
        borderRadius:
            BorderRadius.circular(
          radius,
        ),
      ),
    );
  }

  Widget circle(double size) {
    return Container(
      height: size,
      width: size,
      decoration:
          const BoxDecoration(
        color:
            Color(0xFFE2E8E3),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget card() {
    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 15,
      ),
      padding:
          const EdgeInsets.all(
        17,
      ),
      decoration:
          BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.circular(
          20,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              circle(42),
              const SizedBox(
                width: 10,
              ),
              box(
                width: 110,
                height: 14,
              ),
              const Spacer(),
              box(
                width: 55,
                height: 10,
              ),
            ],
          ),

          const SizedBox(
            height: 17,
          ),

          box(
            width: 190,
            height: 20,
          ),

          const SizedBox(
            height: 10,
          ),

          box(
            width: double.infinity,
            height: 12,
          ),

          const SizedBox(
            height: 7,
          ),

          box(
            width: 230,
            height: 12,
          ),

          const SizedBox(
            height: 17,
          ),

          const Divider(
            color:
                Color(0xFFE2E8E3),
          ),

          const SizedBox(
            height: 10,
          ),

          Row(
            children: [
              box(
                width: 65,
                height: 13,
              ),
              const SizedBox(
                width: 12,
              ),
              box(
                width: 85,
                height: 13,
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) {
    return ListView(
      padding:
          const EdgeInsets.fromLTRB(
        20,
        15,
        20,
        100,
      ),
      children: [
        Container(
          width: double.infinity,
          height: 80,
          margin:
              const EdgeInsets.only(
            bottom: 20,
          ),
          decoration:
              BoxDecoration(
            color:
                const Color(
              0xFFE2E8E3,
            ),
            borderRadius:
                BorderRadius.circular(
              18,
            ),
          ),
        ),
        card(),
        card(),
        card(),
      ],
    );
  }
}