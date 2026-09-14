import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../app_theme_controller.dart';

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

class _CollaborationDetailsPageState extends State<CollaborationDetailsPage> {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> collaboratorDetails = [];

  String journalDescription = '';
  String journalDate = '';

  bool isCollaboratorsLoading = true;

  @override
  void initState() {
    super.initState();

    // Page open hote hi journal information aur
    // collaborators load honge.
    loadPageData();
  }

  // =========================================================
  // LOAD JOURNAL + COLLABORATORS
  // =========================================================

  Future<void> loadPageData() async {
    try {
      // =====================================================
      // JOURNAL DATA
      // =====================================================

      final journalDoc = await firestore
          .collection('journals')
          .doc(widget.journalId)
          .get();

      if (journalDoc.exists) {
        final journalData = journalDoc.data() ?? {};

        journalDescription =
            journalData['description']?.toString().trim() ?? '';

        journalDate = journalData['date']?.toString().trim() ?? '';

        // Agar date field empty hai aur createdAt Timestamp hai
        // to createdAt se date show karne ki koshish.
        if (journalDate.isEmpty) {
          final createdAt = journalData['createdAt'];

          if (createdAt is Timestamp) {
            final date = createdAt.toDate();

            journalDate =
                '${date.day.toString().padLeft(2, '0')}/'
                '${date.month.toString().padLeft(2, '0')}/'
                '${date.year}';
          }
        }
      }

      // =====================================================
      // COLLABORATORS
      // =====================================================

      if (widget.collaborators.isEmpty) {
        if (!mounted) return;

        setState(() {
          collaboratorDetails = [];
          isCollaboratorsLoading = false;
        });

        return;
      }

      // Sab users ko parallel mein load karo.
      final List<DocumentSnapshot<Map<String, dynamic>>> userDocuments =
          await Future.wait(
            widget.collaborators.map((userId) {
              return firestore.collection('users').doc(userId).get();
            }),
          );

      final List<Map<String, dynamic>> temp = [];

      for (int i = 0; i < widget.collaborators.length; i++) {
        final String userId = widget.collaborators[i];

        final userDoc = userDocuments[i];

        if (userDoc.exists) {
          final userData = userDoc.data() ?? {};

          temp.add({
            'id': userId,
            'name': userData['name']?.toString().trim().isNotEmpty == true
                ? userData['name'].toString().trim()
                : 'Unknown User',
            'email': userData['email']?.toString().trim().isNotEmpty == true
                ? userData['email'].toString().trim()
                : 'No email',
          });
        } else {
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
        isCollaboratorsLoading = false;
      });
    } catch (e) {
      debugPrint('Collaboration page error: $e');

      if (!mounted) return;

      setState(() {
        isCollaboratorsLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load collaboration details'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // =========================================================
  // COLLABORATOR CARD
  // =========================================================

  Widget collaboratorCard(Map<String, dynamic> collaborator) {
    final String name = collaborator['name']?.toString() ?? 'Unknown User';

    final String email = collaborator['email']?.toString() ?? 'No email';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ===================================================
          // USER INFORMATION
          // ===================================================
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: AppColors.softAccent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.primaryDark,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.mainText,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Row(
                      children: [
                        const Icon(
                          Icons.email_outlined,
                          size: 14,
                          color: AppColors.secondaryText,
                        ),

                        const SizedBox(width: 5),

                        Expanded(
                          child: Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.softAccent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Collaborator',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ===================================================
          // JOURNAL INFORMATION
          // ===================================================
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.background,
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
                    color: AppColors.secondaryText,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  widget.title.isEmpty ? 'Untitled Journal' : widget.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.mainText,
                  ),
                ),

                if (journalDate.isNotEmpty) ...[
                  const SizedBox(height: 7),

                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.primaryDark,
                      ),

                      const SizedBox(width: 5),

                      Text(
                        journalDate,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // ===================================================
          // DESCRIPTION
          // ===================================================
          if (journalDescription.isNotEmpty) ...[
            const SizedBox(height: 12),

            const Text(
              'What is this journal about?',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.secondaryText,
              ),
            ),

            const SizedBox(height: 5),

            Text(
              journalDescription,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: AppColors.secondaryText,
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
        color: AppColors.softAccent,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_outline,
              color: AppColors.primaryDark,
              size: 25,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Journal Owner',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.secondaryText,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  widget.ownerName.isEmpty ? 'Journal Owner' : widget.ownerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.mainText,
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
      padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: AppColors.softAccent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 30,
              color: AppColors.primaryDark,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'No collaborators yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.mainText,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'No one has joined this journal yet.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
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
      backgroundColor: AppColors.background,

      // =====================================================
      // APP BAR
      // =====================================================
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppColors.mainText,
            size: 20,
          ),
        ),

        title: const Text(
          'Collaborators',
          style: TextStyle(
            color: AppColors.mainText,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      // =====================================================
      // BODY
      // =====================================================
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // =================================================
            // JOURNAL HEADER
            // =================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.softAccent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 18,
                        color: AppColors.primaryDark,
                      ),

                      SizedBox(width: 7),

                      Text(
                        'COLLABORATIVE JOURNAL',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    widget.title.isEmpty ? 'Untitled Journal' : widget.title,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    '${widget.collaborators.length} '
                    '${widget.collaborators.length == 1 ? 'collaborator' : 'collaborators'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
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
                      color: AppColors.mainText,
                    ),
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softAccent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    '${widget.collaborators.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // =================================================
            // COLLABORATOR LIST
            // =================================================
            if (isCollaboratorsLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(
                  child: SizedBox(
                    height: 25,
                    width: 25,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              )
            else if (collaboratorDetails.isEmpty)
              emptyState()
            else
              ...collaboratorDetails.map(
                (collaborator) => collaboratorCard(collaborator),
              ),
          ],
        ),
      ),
    );
  }
}
