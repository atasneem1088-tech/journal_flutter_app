import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_journal_page.dart';
import 'collaboration_details_page.dart';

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
  final FirebaseFirestore firestore =
      FirebaseFirestore.instance;

  User? get currentUser =>
      FirebaseAuth.instance.currentUser;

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

  @override
  void initState() {
    super.initState();
    loadJournalData();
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

      // -------------------------------------------------------
      // LATEST JOURNAL DATA
      // -------------------------------------------------------

      journalTitle =
          data['title']?.toString().trim() ?? widget.title;

      journalDescription =
          data['description']?.toString().trim() ??
              widget.description;

      final rawDate = data['date'];

      if (rawDate is Timestamp) {
        final d = rawDate.toDate();

        journalDate =
            '${d.day}/${d.month}/${d.year}';
      } else {
        journalDate =
            rawDate?.toString().trim() ?? widget.date;
      }

      // -------------------------------------------------------
      // OWNER ID
      // -------------------------------------------------------

      ownerId =
          data['userId']?.toString().trim() ?? '';

      // -------------------------------------------------------
      // COLLABORATORS
      // -------------------------------------------------------

      final dynamic collaboratorsData =
          data['collaborators'];

      if (collaboratorsData is List) {
        collaboratorIds = collaboratorsData
            .map((id) => id.toString().trim())
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();
      } else {
        collaboratorIds = [];
      }

      // Owner should never be shown as collaborator.
      if (ownerId.isNotEmpty) {
        collaboratorIds.remove(ownerId);
      }

      // -------------------------------------------------------
      // OWNER NAME
      // -------------------------------------------------------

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

      // -------------------------------------------------------
      // CURRENT USER STATUS
      // -------------------------------------------------------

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
          docs.first.data()['status']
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
              List<String>.from(collaboratorIds),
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
          content: Text(
            'Please login first.',
          ),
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

      // -------------------------------------------------------
      // CURRENT COLLABORATORS
      // -------------------------------------------------------

      final dynamic collaboratorsData =
          data['collaborators'];

      final List<String> currentCollaborators =
          collaboratorsData is List
              ? collaboratorsData
                  .map(
                    (id) => id.toString().trim(),
                  )
                  .where(
                    (id) => id.isNotEmpty,
                  )
                  .toSet()
                  .toList()
              : <String>[];

      currentCollaborators.remove(ownerId);

      // -------------------------------------------------------
      // ALREADY COLLABORATOR
      // -------------------------------------------------------

      if (currentCollaborators.contains(
        user.uid,
      )) {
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

      // -------------------------------------------------------
      // CHECK PENDING REQUEST
      // -------------------------------------------------------

      final existingPending =
          await firestore
              .collection(
                'collaborationRequests',
              )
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

      // -------------------------------------------------------
      // SENDER NAME
      // -------------------------------------------------------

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

      // -------------------------------------------------------
      // RECEIVER NAME
      // -------------------------------------------------------

      String receiverName =
          ownerName.isEmpty
              ? widget.name
              : ownerName;

      if (receiverName.trim().isEmpty) {
        receiverName = 'Journal Owner';
      }

      // -------------------------------------------------------
      // CREATE REQUEST
      // -------------------------------------------------------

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

      ScaffoldMessenger.of(context).showSnackBar(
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

      ScaffoldMessenger.of(context).showSnackBar(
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
        builder: (context) =>
            AddJournalPage(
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
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(18),
          ),
          title: const Text(
            'Delete Journal',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF26352C),
            ),
          ),
          content: const Text(
            'Are you sure you want to delete this journal? '
            'This action cannot be undone.',
            style: TextStyle(
              color: Color(0xFF657068),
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
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Color(0xFF176B3A),
                  fontWeight: FontWeight.w600,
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
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    Colors.redAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(10),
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
      // -------------------------------------------------------
      // DELETE JOURNAL
      // -------------------------------------------------------

      await firestore
          .collection('journals')
          .doc(widget.journalId)
          .delete();

      // -------------------------------------------------------
      // DELETE RELATED COLLABORATION REQUESTS
      // -------------------------------------------------------

      final requests =
          await firestore
              .collection(
                'collaborationRequests',
              )
              .where(
                'journalId',
                isEqualTo: widget.journalId,
              )
              .get();

      for (final doc in requests.docs) {
        await doc.reference.delete();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Journal deleted successfully',
          ),
          backgroundColor:
              Color(0xFF176B3A),
        ),
      );

      // -------------------------------------------------------
      // GO BACK
      // -------------------------------------------------------

      Navigator.pop(
        context,
        true,
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        deletingJournal = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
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
  // COLLABORATION SECTION
  // =========================================================

  Widget collaborationSection() {
    // -------------------------------------------------------
    // OWNER
    // -------------------------------------------------------

    if (requestStatus == 'owner') {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(
              vertical: 15,
            ),
            decoration: BoxDecoration(
              color:
                  const Color(0xFFE4F0E5),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.verified_outlined,
                  color:
                      Color(0xFF176B3A),
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'You are the owner',
                  style: TextStyle(
                    color:
                        Color(0xFF176B3A),
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // ---------------------------------------------------
          // EDIT BUTTON
          // ---------------------------------------------------

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: deletingJournal
                  ? null
                  : editJournal,
              icon: const Icon(
                Icons.edit_outlined,
              ),
              label: const Text(
                'Edit Journal',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF176B3A),
                foregroundColor:
                    Colors.white,
                disabledBackgroundColor:
                    const Color(0xFF9CAF9F),
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // ---------------------------------------------------
          // DELETE BUTTON
          // ---------------------------------------------------

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: deletingJournal
                  ? null
                  : deleteJournal,
              icon: deletingJournal
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child:
                          CircularProgressIndicator(
                        strokeWidth: 2,
                        color:
                            Colors.redAccent,
                      ),
                    )
                  : const Icon(
                      Icons.delete_outline,
                    ),
              label: Text(
                deletingJournal
                    ? 'Deleting...'
                    : 'Delete Journal',
              ),
              style:
                  OutlinedButton.styleFrom(
                foregroundColor:
                    Colors.redAccent,
                disabledForegroundColor:
                    Colors.grey,
                side: const BorderSide(
                  color: Colors.redAccent,
                ),
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // -------------------------------------------------------
    // ACCEPTED
    // -------------------------------------------------------

    if (requestStatus == 'accepted') {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(
              vertical: 15,
            ),
            decoration: BoxDecoration(
              color:
                  const Color(0xFFE4F0E5),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.group_outlined,
                  color:
                      Color(0xFF176B3A),
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'You are a collaborator',
                  style: TextStyle(
                    color:
                        Color(0xFF176B3A),
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: editJournal,
              icon: const Icon(
                Icons.edit_outlined,
              ),
              label: const Text(
                'Edit Journal',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF176B3A),
                foregroundColor:
                    Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // -------------------------------------------------------
    // PENDING
    // -------------------------------------------------------

    if (requestStatus == 'pending') {
      return Container(
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(
          vertical: 15,
        ),
        decoration: BoxDecoration(
          color:
              const Color(0xFFF1F5E8),
          borderRadius:
              BorderRadius.circular(14),
        ),
        child: const Row(
          mainAxisAlignment:
              MainAxisAlignment.center,
          children: [
            Icon(
              Icons.hourglass_empty,
              color:
                  Color(0xFF657068),
              size: 20,
            ),
            SizedBox(width: 8),
            Text(
              'Request Pending',
              style: TextStyle(
                color:
                    Color(0xFF657068),
                fontWeight:
                    FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    // -------------------------------------------------------
    // REJECTED
    // -------------------------------------------------------

    if (requestStatus == 'rejected') {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color:
                  const Color(0xFFF8EAEA),
              borderRadius:
                  BorderRadius.circular(14),
            ),
            child: const Row(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.close_outlined,
                  color:
                      Color(0xFFB54848),
                  size: 20,
                ),
                SizedBox(width: 8),
                Text(
                  'Request Rejected',
                  style: TextStyle(
                    color:
                        Color(0xFFB54848),
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: requestSending
                  ? null
                  : sendCollaborationRequest,
              icon: const Icon(
                Icons.refresh,
              ),
              label: const Text(
                'Request Again',
              ),
              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF176B3A),
                foregroundColor:
                    Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(
                  vertical: 14,
                ),
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // -------------------------------------------------------
    // SEND REQUEST
    // -------------------------------------------------------

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: requestSending
            ? null
            : sendCollaborationRequest,
        icon: requestSending
            ? const SizedBox(
                height: 18,
                width: 18,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.group_add_outlined,
              ),
        label: Text(
          requestSending
              ? 'Sending...'
              : 'Request Collaboration',
        ),
        style:
            ElevatedButton.styleFrom(
          backgroundColor:
              const Color(0xFF176B3A),
          foregroundColor:
              Colors.white,
          disabledBackgroundColor:
              const Color(0xFF9CAF9F),
          elevation: 0,
          padding:
              const EdgeInsets.symmetric(
            vertical: 14,
          ),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // COLLABORATORS CARD
  // =========================================================

  Widget collaboratorsCard() {
    final int count =
        collaboratorIds.length;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: openCollaborators,
        borderRadius:
            BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding:
              const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                BorderRadius.circular(18),
            border: Border.all(
              color:
                  const Color(0xFFE2EAE3),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 50,
                width: 50,
                decoration: BoxDecoration(
                  color:
                      const Color(0xFFE4F0E5),
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.groups_outlined,
                  color:
                      Color(0xFF176B3A),
                  size: 27,
                ),
              ),

              const SizedBox(width: 13),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Collaborators',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Color(0xFF26352C),
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      count == 0
                          ? 'No collaborators yet'
                          : '$count ${count == 1 ? 'collaborator' : 'collaborators'}',
                      style:
                          const TextStyle(
                        fontSize: 11,
                        color:
                            Color(0xFF7A857D),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                constraints:
                    const BoxConstraints(
                  minWidth: 34,
                ),
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color:
                      const Color(0xFFE8F3E9),
                  borderRadius:
                      BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  textAlign:
                      TextAlign.center,
                  style:
                      const TextStyle(
                    fontSize: 14,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        Color(0xFF176B3A),
                  ),
                ),
              ),

              const SizedBox(width: 9),

              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color:
                    Color(0xFF7A857D),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final displayTitle =
        journalTitle.isEmpty
            ? widget.title
            : journalTitle;

    final displayDescription =
        journalDescription.isEmpty
            ? widget.description
            : journalDescription;

    final displayDate =
        journalDate.isEmpty
            ? widget.date
            : journalDate;

    final displayOwner =
        ownerName.isEmpty
            ? widget.name
            : ownerName;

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
            color:
                Color(0xFF26352C),
            size: 20,
          ),
        ),

        title: const Text(
          'Journal Details',
          style: TextStyle(
            color:
                Color(0xFF26352C),
            fontWeight:
                FontWeight.bold,
          ),
        ),
      ),

      body: isLoading
          ? const Center(
              child:
                  CircularProgressIndicator(
                color:
                    Color(0xFF176B3A),
              ),
            )
          : SingleChildScrollView(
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
                  // JOURNAL CARD
                  // =================================================

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color:
                          const Color(0xFFE8F3E9),
                      borderRadius:
                          BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors.white,
                            borderRadius:
                                BorderRadius.circular(9),
                          ),
                          child: Row(
                            mainAxisSize:
                                MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons
                                    .calendar_today_outlined,
                                size: 14,
                                color:
                                    Color(0xFF176B3A),
                              ),

                              const SizedBox(
                                width: 6,
                              ),

                              Text(
                                displayDate.isEmpty
                                    ? 'No date'
                                    : displayDate,
                                style:
                                    const TextStyle(
                                  fontSize: 11,
                                  fontWeight:
                                      FontWeight.w600,
                                  color:
                                      Color(0xFF536057),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        Text(
                          displayTitle.isEmpty
                              ? 'Untitled Journal'
                              : displayTitle,
                          style:
                              const TextStyle(
                            fontSize: 25,
                            height: 1.2,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                Color(0xFF26352C),
                          ),
                        ),

                        const SizedBox(
                          height: 15,
                        ),

                        Text(
                          displayDescription.isEmpty
                              ? 'No description available.'
                              : displayDescription,
                          style:
                              const TextStyle(
                            fontSize: 15,
                            height: 1.7,
                            color:
                                Color(0xFF657068),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 20,
                  ),

                  // =================================================
                  // OWNER CARD
                  // =================================================

                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(17),
                      border: Border.all(
                        color:
                            const Color(0xFFE2EAE3),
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
                                const Color(0xFFE4F0E5),
                            borderRadius:
                                BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.person_outline,
                            color:
                                Color(0xFF176B3A),
                          ),
                        ),

                        const SizedBox(
                          width: 12,
                        ),

                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Journal Owner',
                                style:
                                    TextStyle(
                                  fontSize: 11,
                                  color:
                                      Color(0xFF7A857D),
                                ),
                              ),

                              const SizedBox(
                                height: 3,
                              ),

                              Text(
                                displayOwner,
                                maxLines: 1,
                                overflow:
                                    TextOverflow.ellipsis,
                                style:
                                    const TextStyle(
                                  fontSize: 15,
                                  fontWeight:
                                      FontWeight.bold,
                                  color:
                                      Color(0xFF26352C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(
                    height: 14,
                  ),

                  // =================================================
                  // COLLABORATORS
                  // =================================================

                  collaboratorsCard(),

                  const SizedBox(
                    height: 24,
                  ),

                  // =================================================
                  // COLLABORATION TITLE
                  // =================================================

                  const Text(
                    'Collaboration',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          Color(0xFF26352C),
                    ),
                  ),

                  const SizedBox(
                    height: 7,
                  ),

                  const Text(
                    'Want to edit this journal together? '
                    'Send a request to the owner.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color:
                          Color(0xFF7A857D),
                    ),
                  ),

                  const SizedBox(
                    height: 14,
                  ),

                  // =================================================
                  // COLLABORATION SECTION
                  // =================================================

                  collaborationSection(),
                ],
              ),
            ),
    );
  }
}