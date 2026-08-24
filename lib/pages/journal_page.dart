import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'add_journal_page.dart';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {

  // =====================================================
  // GET CURRENT USER JOURNALS
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getJournals() {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('journals')
        .where(
          'userId',
          isEqualTo: currentUser.uid,
        )
        .snapshots();
  }

  // =====================================================
  // ADD NEW JOURNAL
  // =====================================================

  Future<void> addNewJournal() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const AddJournalPage(),
      ),
    );
  }

  // =====================================================
  // EDIT JOURNAL
  // =====================================================

  Future<void> editJournal(
    String documentId,
    Map<String, dynamic> journal,
  ) async {
    String oldDate = '';

    if (journal['date'] is Timestamp) {
      final DateTime date =
          (journal['date'] as Timestamp).toDate();

      oldDate =
          '${date.day} ${date.month} ${date.year}';
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddJournalPage(
          oldId: documentId,
          oldTitle: journal['title'] ?? '',
          oldDescription:
              journal['description'] ?? '',
          oldDate: oldDate,
        ),
      ),
    );
  }

  // =====================================================
  // DELETE JOURNAL
  // =====================================================

  Future<void> deleteJournal(
    String documentId,
  ) async {

    final bool? confirm =
        await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(20),
          ),

          title: const Text(
            'Delete Journal',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          content: const Text(
            'Are you sure you want to delete this journal?',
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
                  color: Colors.grey,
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

              style: ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF176B3A),
                foregroundColor:
                    Colors.white,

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

    try {
      await FirebaseFirestore.instance
          .collection('journals')
          .doc(documentId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Journal deleted successfully',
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

  // =====================================================
  // FORMAT DATE
  // =====================================================

  String formatDate(dynamic value) {

    if (value is Timestamp) {
      final DateTime date =
          value.toDate();

      return '${date.day} '
          '${_monthName(date.month)} '
          '${date.year}';
    }

    return '';
  }

  String _monthName(int month) {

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

    return months[month - 1];
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F8F4),

      // =================================================
      // HEADER
      // =================================================

      appBar: AppBar(
        backgroundColor:
            const Color(0xFFF5F8F4),

        elevation: 0,

        centerTitle: false,

        title: const Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            Text(
              'My Journal',
              style: TextStyle(
                color:
                    Color(0xFF26352C),
                fontSize: 25,
                fontWeight:
                    FontWeight.bold,
              ),
            ),

            SizedBox(height: 3),

            Text(
              'Your personal thoughts & memories',
              style: TextStyle(
                color:
                    Color(0xFF7A857D),
                fontSize: 12,
                fontWeight:
                    FontWeight.normal,
              ),
            ),
          ],
        ),

        toolbarHeight: 82,

        actions: [

          Padding(
            padding:
                const EdgeInsets.only(
              right: 18,
            ),

            child: Container(
              height: 44,
              width: 44,

              decoration:
                  BoxDecoration(
                color:
                    const Color(
                  0xFFE4F0E5,
                ),

                borderRadius:
                    BorderRadius.circular(
                  14,
                ),
              ),

              child: const Icon(
                Icons.menu_book_outlined,
                color:
                    Color(0xFF176B3A),
                size: 23,
              ),
            ),
          ),
        ],
      ),

      // =================================================
      // BODY
      // =================================================

      body: StreamBuilder<
          QuerySnapshot<
              Map<String, dynamic>>>(
        stream: getJournals(),

        builder: (
          context,
          snapshot,
        ) {

          // ---------------------------------------------
          // LOADING
          // ---------------------------------------------

          if (snapshot.connectionState ==
              ConnectionState.waiting) {

            return const Center(
              child:
                  CircularProgressIndicator(
                color:
                    Color(0xFF176B3A),
              ),
            );
          }

          // ---------------------------------------------
          // ERROR
          // ---------------------------------------------

          if (snapshot.hasError) {

            return Center(
              child: Padding(
                padding:
                    const EdgeInsets.all(25),

                child: Text(
                  'Something went wrong.\n\n'
                  '${snapshot.error}',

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

          // ---------------------------------------------
          // DATA
          // ---------------------------------------------

          final journals =
              snapshot.data?.docs.toList()
                  ?? [];

          // Sort latest first
          journals.sort((a, b) {

            final dataA = a.data();
            final dataB = b.data();

            final Timestamp? dateA =
                dataA['date'] is Timestamp
                    ? dataA['date']
                        as Timestamp
                    : null;

            final Timestamp? dateB =
                dataB['date'] is Timestamp
                    ? dataB['date']
                        as Timestamp
                    : null;

            if (dateA == null &&
                dateB == null) {
              return 0;
            }

            if (dateA == null) {
              return 1;
            }

            if (dateB == null) {
              return -1;
            }

            return dateB.compareTo(dateA);
          });

          // ---------------------------------------------
          // EMPTY
          // ---------------------------------------------

          if (journals.isEmpty) {
            return _emptyState();
          }

          // ---------------------------------------------
          // JOURNAL LIST
          // ---------------------------------------------

          return ListView(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              5,
              20,
              100,
            ),

            children: [

              // JOURNAL COUNT
              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),

                decoration:
                    BoxDecoration(
                  color: Colors.white,

                  borderRadius:
                      BorderRadius.circular(
                    16,
                  ),

                  border: Border.all(
                    color:
                        const Color(
                      0xFFE2EAE3,
                    ),
                  ),
                ),

                child: Row(
                  children: [

                    Container(
                      height: 38,
                      width: 38,

                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFFE5F1E6,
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
                            .auto_stories_outlined,
                        color:
                            Color(
                          0xFF176B3A,
                        ),
                        size: 20,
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
                            'Your Entries',
                            style:
                                TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  FontWeight.bold,
                              color:
                                  Color(
                                0xFF26352C,
                              ),
                            ),
                          ),

                          const SizedBox(
                            height: 2,
                          ),

                          Text(
                            '${journals.length} '
                            '${journals.length == 1 ? 'journal' : 'journals'}',
                            style:
                                const TextStyle(
                              fontSize: 11,
                              color:
                                  Color(
                                0xFF7A857D,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons
                          .check_circle_outline,
                      color:
                          Color(0xFF176B3A),
                      size: 21,
                    ),
                  ],
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              // SECTION TITLE
              const Text(
                'All Journals',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight:
                      FontWeight.bold,
                  color:
                      Color(0xFF26352C),
                ),
              ),

              const SizedBox(
                height: 4,
              ),

              const Text(
                'Your saved journal entries',
                style: TextStyle(
                  fontSize: 12,
                  color:
                      Color(0xFF7A857D),
                ),
              ),

              const SizedBox(
                height: 14,
              ),

              // CARDS
              ...journals
                  .asMap()
                  .entries
                  .map(
                (entry) {

                  final int index =
                      entry.key;

                  final document =
                      entry.value;

                  final journal =
                      document.data();

                  return JournalCard(
                    title:
                        journal['title']
                            ?? '',

                    description:
                        journal[
                              'description']
                            ?? '',

                    date:
                        formatDate(
                      journal['date'],
                    ),

                    cardColor:
                        _getCardColor(
                      index,
                    ),

                    onEdit: () {
                      editJournal(
                        document.id,
                        journal,
                      );
                    },

                    onDelete: () {
                      deleteJournal(
                        document.id,
                      );
                    },
                  );
                },
              ),
            ],
          );
        },
      ),

      // =================================================
      // ONLY ONE + BUTTON
      // =================================================

      floatingActionButton:
          FloatingActionButton(
        onPressed:
            addNewJournal,

        backgroundColor:
            const Color(0xFF176B3A),

        elevation: 5,

        shape:
            RoundedRectangleBorder(
          borderRadius:
              BorderRadius.circular(
            17,
          ),
        ),

        child: const Icon(
          Icons.add,
          color: Colors.white,
          size: 28,
        ),
      ),
    );
  }

  // =====================================================
  // EMPTY STATE
  // =====================================================

  Widget _emptyState() {

    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            Container(
              height: 90,
              width: 90,

              decoration:
                  const BoxDecoration(
                color:
                    Color(0xFFE5F1E6),
                shape:
                    BoxShape.circle,
              ),

              child: const Icon(
                Icons
                    .menu_book_outlined,
                color:
                    Color(0xFF176B3A),
                size: 42,
              ),
            ),

            const SizedBox(
              height: 20,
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
              'Start writing your first journal\n'
              'and keep your memories safe.',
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
              height: 22,
            ),

            ElevatedButton.icon(
              onPressed:
                  addNewJournal,

              icon: const Icon(
                Icons.add,
                size: 19,
              ),

              label: const Text(
                'Write Journal',
              ),

              style:
                  ElevatedButton.styleFrom(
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

  // =====================================================
  // CARD COLORS
  // =====================================================

  Color _getCardColor(
      int index) {

    const colors = [

      Color(0xFFE8F3E9),

      Color(0xFFF1F5E8),

      Color(0xFFE8F1F4),

      Color(0xFFF5F0E7),

    ];

    return colors[
        index % colors.length];
  }
}

// =========================================================
// JOURNAL CARD
// =========================================================

class JournalCard extends StatelessWidget {

  final String date;
  final String title;
  final String description;
  final Color cardColor;

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const JournalCard({
    super.key,

    required this.date,
    required this.title,
    required this.description,
    required this.cardColor,

    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(
      BuildContext context) {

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
        color: cardColor,

        borderRadius:
            BorderRadius.circular(
          20,
        ),

        border: Border.all(
          color:
              Colors.white,
          width: 1.2,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment
                .start,

        children: [

          // ===========================================
          // DATE + ACTIONS
          // ===========================================

          Row(
            children: [

              Container(
                padding:
                    const EdgeInsets
                        .symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),

                decoration:
                    BoxDecoration(
                  color:
                      Colors.white
                          .withOpacity(
                    0.75,
                  ),

                  borderRadius:
                      BorderRadius
                          .circular(
                    9,
                  ),
                ),

                child: Row(
                  children: [

                    const Icon(
                      Icons
                          .calendar_today_outlined,
                      size: 13,
                      color:
                          Color(
                        0xFF176B3A,
                      ),
                    ),

                    const SizedBox(
                      width: 6,
                    ),

                    Text(
                      date.isEmpty
                          ? 'No date'
                          : date,

                      style:
                          const TextStyle(
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            Color(
                          0xFF536057,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // EDIT
              if (onEdit != null)
                _actionButton(
                  icon:
                      Icons
                          .edit_outlined,
                  onTap:
                      onEdit!,
                ),

              const SizedBox(
                width: 6,
              ),

              // DELETE
              if (onDelete != null)
                _actionButton(
                  icon:
                      Icons
                          .delete_outline,
                  onTap:
                      onDelete!,
                  isDelete: true,
                ),
            ],
          ),

          const SizedBox(
            height: 15,
          ),

          // ===========================================
          // TITLE
          // ===========================================

          Text(
            title,
            maxLines: 2,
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
            description,
            maxLines: 4,
            overflow:
                TextOverflow.ellipsis,

            style:
                const TextStyle(
              fontSize: 13,
              height: 1.5,
              color:
                  Color(0xFF657068),
            ),
          ),

          const SizedBox(
            height: 14,
          ),

          // ===========================================
          // BOTTOM
          // ===========================================

          Row(
            children: [

              const Icon(
                Icons
                    .auto_stories_outlined,
                size: 17,
                color:
                    Color(0xFF607067),
              ),

              const SizedBox(
                width: 6,
              ),

              const Text(
                'Journal entry',
                style:
                    TextStyle(
                  fontSize: 11,
                  color:
                      Color(0xFF607067),
                ),
              ),

              const Spacer(),

              const Icon(
                Icons
                    .arrow_forward_ios,
                size: 12,
                color:
                    Color(0xFF176B3A),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =====================================================
  // ACTION BUTTON
  // =====================================================

  Widget _actionButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isDelete = false,
  }) {

    return InkWell(
      onTap: onTap,

      borderRadius:
          BorderRadius.circular(
        10,
      ),

      child: Container(
        height: 34,
        width: 34,

        decoration:
            BoxDecoration(
          color: Colors.white
              .withOpacity(
            0.75,
          ),

          borderRadius:
              BorderRadius.circular(
            10,
          ),
        ),

        child: Icon(
          icon,

          size: 18,

          color: isDelete
              ? const Color(
                  0xFFB54848,
                )
              : const Color(
                  0xFF536057,
                ),
        ),
      ),
    );
  }
}