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
  Stream<QuerySnapshot> getJournals() {
    User? currentUser =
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

  Future<void> addNewJournal() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const AddJournalPage(),
      ),
    );
  }

  Future<void> editJournal(
    String documentId,
    Map<String, dynamic> journal,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddJournalPage(
          oldId: documentId,
          oldTitle: journal['title'],
          oldDescription:
              journal['description'],
        ),
      ),
    );
  }

  Future<void> deleteJournal(
    String documentId,
  ) async {

    // Confirmation dialog
    bool? confirm = await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Delete Journal',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          content: const Text(
            'Are you sure you want to delete this journal?',
          ),

          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(20),
          ),

          actions: [

            // CANCEL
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

            // DELETE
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
                    const Color(0xFFE94988),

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

    // Agar Cancel kiya
    if (confirm != true) {
      return;
    }

    // Current logged-in user
    User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF2F6EF),

      appBar: AppBar(
        backgroundColor:
            const Color(0xFFF2F6EF),

        elevation: 0,

        title: const Text(
          'My Journal',

          style: TextStyle(
            color: Color(0xFF30352F),
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            onPressed: () {},

            icon: const Icon(
              Icons.search,
              color: Color(0xFF30352F),
            ),
          ),
        ],
      ),

      body: Padding(
        padding:
            const EdgeInsets.symmetric(
          horizontal: 20,
        ),

        child: Column(
          children: [

            const SizedBox(height: 20),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: getJournals(),

                builder:
                    (context, snapshot) {

                  if (snapshot
                          .connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child:
                          CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Error: ${snapshot.error}',
                      ),
                    );
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: Text(
                        'No journals yet',
                      ),
                    );
                  }

                  final firestoreJournals =
                      snapshot.data!.docs.toList();

                  firestoreJournals.sort(
                    (a, b) {

                      final journalA =
                          a.data()
                              as Map<String, dynamic>;

                      final journalB =
                          b.data()
                              as Map<String, dynamic>;

                      final dateA =
                          journalA['date']
                              as Timestamp?;

                      final dateB =
                          journalB['date']
                              as Timestamp?;

                      if (dateA == null ||
                          dateB == null) {
                        return 0;
                      }

                      return dateA.compareTo(
                        dateB,
                      );
                    },
                  );

                  if (firestoreJournals
                      .isEmpty) {
                    return const Center(
                      child: Text(
                        'No journals yet',

                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount:
                        firestoreJournals.length,

                    itemBuilder:
                        (context, index) {

                      final document =
                          firestoreJournals[index];

                      final journal =
                          document.data()
                              as Map<String, dynamic>;

                      final documentId =
                          document.id;

                      String date = '';

                      if (journal['date']
                          is Timestamp) {

                        final dateTime =
                            (journal['date']
                                    as Timestamp)
                                .toDate();

                        date =
                            '${dateTime.day} '
                            '${dateTime.month} '
                            '${dateTime.year}';
                      }

                      return JournalCard(

                        date: date,

                        title:
                            journal['title'] ??
                                '',

                        description:
                            journal['description'] ??
                                '',

                        cardColor:
                            _getCardColor(index),

                        // EDIT
                        onEdit: () {
                          editJournal(
                            documentId,
                            journal,
                          );
                        },

                        // DELETE
                        onDelete: () {
                          deleteJournal(
                            documentId,
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),

      floatingActionButton:
          FloatingActionButton(
        backgroundColor:
            const Color(0xFFE94988),

        onPressed: addNewJournal,

        child: const Icon(
          Icons.add,
          color: Colors.white,
        ),
      ),
    );
  }

  Color _getCardColor(int index) {

    final colors = [
      const Color(0xFFFFE6DE),
      const Color(0xFFFFF0C7),
      const Color(0xFFDDF2F2),
      const Color(0xFFE5F2D9),
    ];

    return colors[
        index % colors.length];
  }
}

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
  Widget build(BuildContext context) {

    return Container(
      margin:
          const EdgeInsets.only(
        bottom: 15,
      ),

      padding:
          const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: cardColor,

        borderRadius:
            BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Row(
            mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,

            children: [

              Row(
                children: [

                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 14,
                    color: Colors.grey,
                  ),

                  const SizedBox(width: 6),

                  Text(
                    date,

                    style:
                        const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),

              Row(
                children: [

                  // EDIT
                  if (onEdit != null)
                    IconButton(
                      onPressed: onEdit,

                      icon: const Icon(
                        Icons.edit_outlined,

                        size: 19,

                        color:
                            Color(0xFF555555),
                      ),
                    ),

                  // DELETE
                  if (onDelete != null)
                    IconButton(
                      onPressed: onDelete,

                      icon: const Icon(
                        Icons.delete_outline,

                        size: 20,

                        color:
                            Color(0xFFE94988),
                      ),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 4),

          Text(
            title,

            style: const TextStyle(
              fontSize: 18,
              fontWeight:
                  FontWeight.bold,

              color:
                  Color(0xFF30352F),
            ),
          ),

          const SizedBox(height: 8),

          Text(
            description,

            maxLines: 3,

            overflow:
                TextOverflow.ellipsis,

            style: const TextStyle(
              fontSize: 13,
              height: 1.5,

              color:
                  Color(0xFF687064),
            ),
          ),
        ],
      ),
    );
  }
}