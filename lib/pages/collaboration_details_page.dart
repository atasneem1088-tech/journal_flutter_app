
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CollaborationDetailsPage extends StatefulWidget {
  final String journalId;
  final String title;
  final String ownerId;
  final String ownerName;
  final List<String> collaborators;

  const CollaborationDetailsPage({
    super.key,
    required this.journalId,
    required this.title,
    required this.ownerId,
    required this.ownerName,
    required this.collaborators,
  });

  @override
  State<CollaborationDetailsPage> createState() =>
      _CollaborationDetailsPageState();
}

class _CollaborationDetailsPageState
    extends State<CollaborationDetailsPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  bool isLoading = true;

  List<Map<String, dynamic>> collaboratorDetails = [];

  String journalDescription = '';
  String journalDate = '';

  @override
  void initState() {
    super.initState();
    loadCollaboratorDetails();
  }

  // =========================================================
  // LOAD COLLABORATORS + JOURNAL DATA
  // =========================================================

  Future<void> loadCollaboratorDetails() async {
    try {
      // -------------------------------------------------------
      // LOAD JOURNAL
      // -------------------------------------------------------

      final journalDoc = await firestore
          .collection('journals')
          .doc(widget.journalId)
          .get();

      if (journalDoc.exists) {
        final journalData = journalDoc.data() ?? {};

        journalDescription =
            journalData['description']?.toString() ?? '';

        journalDate =
            journalData['date']?.toString() ?? '';
      }

      // -------------------------------------------------------
      // LOAD EACH COLLABORATOR
      // -------------------------------------------------------

      final List<Map<String, dynamic>> temp = [];

      for (final userId in widget.collaborators) {
        try {
          final userDoc = await firestore
              .collection('users')
              .doc(userId)
              .get();

          if (userDoc.exists) {
            final userData = userDoc.data() ?? {};

            temp.add({
              'id': userId,
              'name':
                  userData['name']?.toString() ?? 'Unknown User',
              'email':
                  userData['email']?.toString() ?? 'No email',
            });
          } else {
            temp.add({
              'id': userId,
              'name': 'Unknown User',
              'email': 'No email available',
            });
          }
        } catch (_) {
          temp.add({
            'id': userId,
            'name': 'Unknown User',
            'email': 'No email available',
          });
        }
      }

      if (!mounted) return;

      setState(() {
        collaboratorDetails = temp;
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
            'Error loading collaborators: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // COLLABORATOR CARD
  // =========================================================

  Widget collaboratorCard(
    Map<String, dynamic> collaborator,
  ) {
    final String name =
        collaborator['name']?.toString() ?? 'Unknown User';

    final String email =
        collaborator['email']?.toString() ?? 'No email';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE2EAE3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---------------------------------------------------
          // USER
          // ---------------------------------------------------

          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F0E5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: Color(0xFF176B3A),
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF26352C),
                      ),
                    ),

                    const SizedBox(height: 5),

                    Row(
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          size: 14,
                          color: Color(0xFF7A857D),
                        ),

                        const SizedBox(width: 5),

                        Expanded(
                          child: Text(
                            email,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF7A857D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F3E9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Collaborator',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF176B3A),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ---------------------------------------------------
          // JOURNAL INFORMATION
          // ---------------------------------------------------

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F8F4),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Journal',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF7A857D),
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF26352C),
                  ),
                ),

                if (journalDate.isNotEmpty) ...[
                  const SizedBox(height: 7),

                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: Color(0xFF176B3A),
                      ),

                      const SizedBox(width: 5),

                      Text(
                        journalDate,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF657068),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ---------------------------------------------------
          // WHAT IS THIS JOURNAL ABOUT?
          // ---------------------------------------------------

          if (journalDescription.isNotEmpty) ...[
            const SizedBox(height: 12),

            const Text(
              'What is this journal about?',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF536057),
              ),
            ),

            const SizedBox(height: 5),

            Text(
              journalDescription,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Color(0xFF7A857D),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // OWNER CARD
  // =========================================================

  Widget ownerCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3E9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_outline,
              color: Color(0xFF176B3A),
              size: 25,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  'Journal Owner',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF657068),
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  widget.ownerName.isEmpty
                      ? 'Journal Owner'
                      : widget.ownerName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF26352C),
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
  // EMPTY STATE
  // =========================================================

  Widget emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 35,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE2EAE3),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F3E9),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 30,
              color: Color(0xFF176B3A),
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'No collaborators yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF26352C),
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'No one has joined this journal yet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF7A857D),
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
      backgroundColor: const Color(0xFFF5F8F4),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F8F4),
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
          'Collaborators',
          style: TextStyle(
            color: Color(0xFF26352C),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF176B3A),
              ),
            )
          : SingleChildScrollView(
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
                  // JOURNAL HEADER
                  // =================================================

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8F3E9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 18,
                              color: Color(0xFF176B3A),
                            ),
                            SizedBox(width: 7),
                            Text(
                              'COLLABORATIVE JOURNAL',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                                color: Color(0xFF176B3A),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF26352C),
                          ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          '${collaboratorDetails.length} '
                          '${collaboratorDetails.length == 1 ? 'collaborator' : 'collaborators'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF657068),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // =================================================
                  // OWNER
                  // =================================================

                  ownerCard(),

                  // =================================================
                  // COLLABORATORS TITLE
                  // =================================================

                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Collaborators',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF26352C),
                          ),
                        ),
                      ),

                      Container(
                        padding:
                            const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F3E9),
                          borderRadius:
                              BorderRadius.circular(9),
                        ),
                        child: Text(
                          '${collaboratorDetails.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF176B3A),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // =================================================
                  // COLLABORATOR LIST
                  // =================================================

                  if (collaboratorDetails.isEmpty)
                    emptyState()
                  else
                    ...collaboratorDetails.map(
                      (collaborator) =>
                          collaboratorCard(collaborator),
                    ),
                ],
              ),
            ),
    );
  }
}
