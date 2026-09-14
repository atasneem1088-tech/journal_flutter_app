import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_journal_page.dart';
import 'journal_detail_page.dart';
import '../app_theme_controller.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;

  User? get currentUser => auth.currentUser;

  // =========================================================
  // THEME COLORS
  // =========================================================

  Color background(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppColors.backgroundDark
      : AppColors.background;

  Color cardColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppColors.inputBackgroundDark
      : AppColors.inputBackground;

  Color textColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppColors.mainTextDark
      : AppColors.mainText;

  Color secondaryColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppColors.secondaryTextDark
      : AppColors.secondaryText;

  Color borderColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppColors.borderDark
      : AppColors.border;

  Color primaryColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? AppColors.accent
      : AppColors.primary;

  Color softColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF342D28)
      : AppColors.softAccent;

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

  Stream<QuerySnapshot<Map<String, dynamic>>> getCollaborationRequests() {
    final user = currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return firestore
        .collection('collaborationRequests')
        .where('receiverId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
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
      final doc = await firestore.collection('users').doc(userId).get();

      if (!doc.exists) {
        return 'Unknown User';
      }

      final data = doc.data() ?? {};

      final name = data['name']?.toString().trim() ?? '';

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
      MaterialPageRoute(builder: (context) => const AddJournalPage()),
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
    final title = journal['title']?.toString() ?? '';

    final description = journal['description']?.toString() ?? '';

    final date = formatDate(journal['date']);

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

  Future<void> deleteJournal(String journalId, String title) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark
              ? AppColors.inputBackgroundDark
              : AppColors.inputBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            'Delete Journal?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: textColor(context),
            ),
          ),
          content: Text(
            title.isEmpty
                ? 'Are you sure you want to delete this journal?'
                : 'Are you sure you want to delete "$title"?',
            style: TextStyle(color: secondaryColor(context), height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: Text(
                'Cancel',
                style: TextStyle(color: secondaryColor(context)),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB54848),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await firestore.collection('journals').doc(journalId).delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: primaryColor(context),
          content: const Text('Journal deleted successfully.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting journal: $e')));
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
        builder: (context) => JournalDetailPage(
          journalId: journalId,
          name: userName,
          title: journal['title']?.toString() ?? '',
          description: journal['description']?.toString() ?? '',
          date: formatDate(journal['date']),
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
    final journalId = request['journalId']?.toString() ?? '';

    final senderId = request['senderId']?.toString() ?? '';

    if (journalId.isEmpty || senderId.isEmpty) {
      return;
    }

    try {
      final journalRef = firestore.collection('journals').doc(journalId);

      final journalDoc = await journalRef.get();

      if (!journalDoc.exists) {
        throw Exception('Journal not found.');
      }

      await journalRef.update({
        'collaborators': FieldValue.arrayUnion([senderId]),
      });

      await firestore.collection('collaborationRequests').doc(requestId).update(
        {'status': 'accepted', 'respondedAt': FieldValue.serverTimestamp()},
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: primaryColor(context),
          content: const Text('Collaboration request accepted.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error accepting request: $e')));
    }
  }

  // =========================================================
  // REJECT COLLABORATION REQUEST
  // =========================================================

  Future<void> rejectRequest(String requestId) async {
    try {
      await firestore.collection('collaborationRequests').doc(requestId).update(
        {'status': 'rejected', 'respondedAt': FieldValue.serverTimestamp()},
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: primaryColor(context),
          content: const Text('Collaboration request rejected.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error rejecting request: $e')));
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

    final title = journal['title']?.toString() ?? '';

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark
          ? AppColors.inputBackgroundDark
          : AppColors.inputBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: borderColor(context),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 22),

                Row(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: softColor(context),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        Icons.menu_book_outlined,
                        color: primaryColor(context),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        title.isEmpty ? 'Untitled Journal' : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textColor(context),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: softColor(context),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      color: primaryColor(context),
                    ),
                  ),
                  title: Text(
                    'Edit Journal',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: textColor(context),
                    ),
                  ),
                  subtitle: Text(
                    'Make changes to this journal',
                    style: TextStyle(
                      fontSize: 11,
                      color: secondaryColor(context),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);

                    editJournal(journalId, journal);
                  },
                ),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8EAEA),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Color(0xFFB54848),
                    ),
                  ),
                  title: const Text(
                    'Delete Journal',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB54848),
                    ),
                  ),
                  subtitle: Text(
                    'Permanently remove this journal',
                    style: TextStyle(
                      fontSize: 11,
                      color: secondaryColor(context),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);

                    deleteJournal(journalId, title);
                  },
                ),

                const SizedBox(height: 5),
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

  Widget requestCard(String requestId, Map<String, dynamic> request) {
    final senderName = request['senderName']?.toString().trim() ?? 'Someone';

    final journalTitle =
        request['journalTitle']?.toString().trim() ?? 'Journal';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  color: softColor(context),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.person_add_alt_1_outlined,
                  color: primaryColor(context),
                  size: 21,
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor(context),
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      'Wants to collaborate with you',
                      style: TextStyle(
                        fontSize: 10,
                        color: secondaryColor(context),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: softColor(context),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  'Pending',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: primaryColor(context),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: softColor(context).withOpacity(
                Theme.of(context).brightness == Brightness.dark ? 0.65 : 0.55,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    color: cardColor(context),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.menu_book_outlined,
                    color: primaryColor(context),
                    size: 19,
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'JOURNAL',
                        style: TextStyle(
                          fontSize: 8,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w600,
                          color: secondaryColor(context),
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        journalTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: textColor(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 13),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 16, color: primaryColor(context)),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  '$senderName will be able to edit this journal after you accept.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: secondaryColor(context),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    rejectRequest(requestId);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB54848),
                    side: const BorderSide(color: Color(0xFFD9B3B3)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.close, size: 16),
                      SizedBox(width: 5),
                      Text('Reject', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    acceptRequest(requestId, request);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor(context),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check, size: 16),
                      SizedBox(width: 5),
                      Text('Accept', style: TextStyle(fontSize: 12)),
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
    final title = journal['title']?.toString().trim() ?? '';

    final description = journal['description']?.toString().trim() ?? '';

    final date = formatDate(journal['date']);

    String preview = description.replaceAll('\n', ' ').trim();

    if (preview.isEmpty) {
      preview = 'No description';
    }

    final rawCollaborators = journal['collaborators'];

    int collaboratorCount = 0;

    if (rawCollaborators is List) {
      collaboratorCount = rawCollaborators
          .map((e) => e.toString())
          .where((id) => id.isNotEmpty)
          .toSet()
          .length;
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: cardColor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor(context)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            openJournalDetail(journalId, journal, userName);
          },
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 43,
                      width: 43,
                      decoration: BoxDecoration(
                        color: softColor(context),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isCollaborator
                            ? Icons.groups_outlined
                            : Icons.person_outline,
                        color: primaryColor(context),
                        size: 21,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isCollaborator ? 'Shared Journal' : 'My Journal',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: primaryColor(context),
                            ),
                          ),

                          const SizedBox(height: 3),

                          Text(
                            userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: textColor(context),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Text(
                      date,
                      style: TextStyle(
                        fontSize: 9,
                        color: secondaryColor(context),
                      ),
                    ),

                    if (isOwner) ...[
                      const SizedBox(width: 3),
                      IconButton(
                        onPressed: () {
                          showJournalOptions(journalId, journal, isOwner);
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                        icon: Icon(
                          Icons.more_vert,
                          size: 20,
                          color: secondaryColor(context),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 16),

                Text(
                  title.isEmpty ? 'Untitled Journal' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor(context),
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  preview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: secondaryColor(context),
                  ),
                ),

                const SizedBox(height: 15),

                Divider(height: 1, color: borderColor(context)),

                const SizedBox(height: 11),

                Row(
                  children: [
                    if (isOwner)
                      _statusChip(context, Icons.verified_outlined, 'Owner'),

                    if (isCollaborator)
                      _statusChip(
                        context,
                        Icons.group_outlined,
                        'Collaborator',
                      ),

                    if (collaboratorCount > 0) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: softColor(context),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 13,
                              color: secondaryColor(context),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$collaboratorCount',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: secondaryColor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const Spacer(),

                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: primaryColor(context),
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

  Widget _statusChip(BuildContext context, IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: softColor(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: primaryColor(context)),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: primaryColor(context),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // SECTION HEADER
  // =========================================================

  Widget sectionHeader({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required int count,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: softColor(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor(context)),
      ),
      child: Row(
        children: [
          Container(
            height: 45,
            width: 45,
            decoration: BoxDecoration(
              color: cardColor(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: primaryColor(context), size: 23),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: textColor(context),
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: secondaryColor(context),
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: cardColor(context),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: primaryColor(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget emptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 45),
      child: Column(
        children: [
          Container(
            height: 88,
            width: 88,
            decoration: BoxDecoration(
              color: softColor(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.menu_book_outlined,
              size: 40,
              color: primaryColor(context),
            ),
          ),

          const SizedBox(height: 19),

          Text(
            'No journals yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor(context),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            'Start writing your thoughts, memories '
            'and experiences.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: secondaryColor(context),
            ),
          ),

          const SizedBox(height: 20),

          ElevatedButton.icon(
            onPressed: addJournal,
            icon: const Icon(Icons.add, size: 19),
            label: const Text('Create Journal'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor(context),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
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
    final user = currentUser;

    if (user == null) {
      return Scaffold(
        backgroundColor: background(context),
        body: Center(
          child: Text(
            'Please login first.',
            style: TextStyle(color: textColor(context)),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background(context),

      // =====================================================
      // PROFILE-STYLE HEADER
      // =====================================================
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'My Journals',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                            color: textColor(context),
                          ),
                        ),

                        const SizedBox(height: 4),

                        Text(
                          'Your thoughts, stories & memories',
                          style: TextStyle(
                            fontSize: 11,
                            color: secondaryColor(context),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Container(
                    height: 45,
                    width: 45,
                    decoration: BoxDecoration(
                      color: primaryColor(context),
                      borderRadius: BorderRadius.circular(14),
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
                ],
              ),
            ),

            // =================================================
            // BODY
            // =================================================
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: getJournals(),
                builder: (context, journalSnapshot) {
                  if (journalSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const JournalPageShimmer();
                  }

                  if (journalSnapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(25),
                        child: Text(
                          'Unable to load journals.\n\n'
                          '${journalSnapshot.error}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: const Color(0xFFB54848)),
                        ),
                      ),
                    );
                  }

                  final allDocuments = journalSnapshot.data?.docs ?? [];

                  final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                  documents = [];

                  for (final document in allDocuments) {
                    final data = document.data();

                    final ownerId = data['userId']?.toString() ?? '';

                    final rawCollaborators = data['collaborators'];

                    final List<String> collaborators = rawCollaborators is List
                        ? rawCollaborators
                              .map((item) => item.toString().trim())
                              .where((id) => id.isNotEmpty)
                              .toSet()
                              .toList()
                        : <String>[];

                    final isOwner = ownerId == user.uid;

                    final isCollaborator = collaborators.contains(user.uid);

                    if (isOwner || isCollaborator) {
                      documents.add(document);
                    }
                  }

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: getCollaborationRequests(),
                    builder: (context, requestSnapshot) {
                      final requests = requestSnapshot.data?.docs ?? [];

                      return RefreshIndicator(
                        color: primaryColor(context),
                        onRefresh: () async {
                          setState(() {});
                        },
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                          children: [
                            // =================================
                            // COLLABORATION REQUESTS
                            // =================================
                            if (requests.isNotEmpty) ...[
                              sectionHeader(
                                context: context,
                                icon: Icons.group_outlined,
                                title: 'Collaboration Requests',
                                subtitle:
                                    '${requests.length} pending ${requests.length == 1 ? 'request' : 'requests'}',
                                count: requests.length,
                              ),

                              ...requests.map((document) {
                                return requestCard(
                                  document.id,
                                  document.data(),
                                );
                              }),

                              const SizedBox(height: 8),
                            ],

                            // =================================
                            // JOURNAL HEADER
                            // =================================
                            if (documents.isNotEmpty)
                              sectionHeader(
                                context: context,
                                icon: Icons.auto_stories_outlined,
                                title: 'Your Journal Space',
                                subtitle:
                                    '${documents.length} ${documents.length == 1 ? 'journal' : 'journals'} available',
                                count: documents.length,
                              ),

                            // =================================
                            // EMPTY
                            // =================================
                            if (documents.isEmpty && requests.isEmpty)
                              emptyState(),

                            // =================================
                            // JOURNALS
                            // =================================
                            ...documents.map((document) {
                              final journal = document.data();

                              final ownerId =
                                  journal['userId']?.toString() ?? '';

                              final rawCollaborators = journal['collaborators'];

                              final List<String> collaborators =
                                  rawCollaborators is List
                                  ? rawCollaborators
                                        .map((item) => item.toString())
                                        .toList()
                                  : [];

                              final isOwner = ownerId == user.uid;

                              final isCollaborator = collaborators.contains(
                                user.uid,
                              );

                              return FutureBuilder<String>(
                                future: getUserName(ownerId),
                                builder: (context, userSnapshot) {
                                  final name =
                                      userSnapshot.data ?? 'Loading...';

                                  return journalCard(
                                    journalId: document.id,
                                    journal: journal,
                                    userName: name,
                                    isOwner: isOwner,
                                    isCollaborator: isCollaborator,
                                  );
                                },
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      // =====================================================
      // FLOATING ADD BUTTON
      // =====================================================
      floatingActionButton: FloatingActionButton(
        onPressed: addJournal,
        backgroundColor: primaryColor(context),
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        child: const Icon(Icons.edit_outlined, size: 23),
      ),
    );
  }
}

// =============================================================
// JOURNAL PAGE SHIMMER
// =============================================================

class JournalPageShimmer extends StatelessWidget {
  const JournalPageShimmer({super.key});

  Widget box({
    required double width,
    required double height,
    double radius = 8,
    required BuildContext context,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF39322D) : const Color(0xFFE5DED7),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget circle(double size, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF39322D) : const Color(0xFFE5DED7),
        shape: BoxShape.circle,
      ),
    );
  }

  Widget card(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.inputBackgroundDark
            : AppColors.inputBackground,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              circle(42, context),

              const SizedBox(width: 10),

              box(width: 110, height: 14, context: context),

              const Spacer(),

              box(width: 55, height: 10, context: context),
            ],
          ),

          const SizedBox(height: 17),

          box(width: 190, height: 20, context: context),

          const SizedBox(height: 10),

          box(width: double.infinity, height: 12, context: context),

          const SizedBox(height: 7),

          box(width: 230, height: 12, context: context),

          const SizedBox(height: 17),

          Divider(color: isDark ? AppColors.borderDark : AppColors.border),

          const SizedBox(height: 10),

          Row(
            children: [
              box(width: 65, height: 13, context: context),

              const SizedBox(width: 12),

              box(width: 85, height: 13, context: context),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 100),
      children: [
        box(width: double.infinity, height: 72, radius: 20, context: context),

        const SizedBox(height: 18),

        card(context),
        card(context),
        card(context),
      ],
    );
  }
}
