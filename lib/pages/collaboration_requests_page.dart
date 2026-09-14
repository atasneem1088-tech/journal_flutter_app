import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../app_theme_controller.dart';

class CollaborationRequestPage extends StatelessWidget {
  final String userId;

  const CollaborationRequestPage({super.key, required this.userId});

  // ============================================================
  // ACCEPT REQUEST
  // LOGIC SAME
  // ============================================================

  Future<void> acceptRequest(
    BuildContext context,
    String requestId,
    Map<String, dynamic> request,
  ) async {
    try {
      final journalId = request['journalId'];
      final senderId = request['senderId'];

      if (journalId == null || senderId == null) {
        throw Exception('Invalid collaboration request.');
      }

      final journalRef = FirebaseFirestore.instance
          .collection('journals')
          .doc(journalId);

      final journalSnapshot = await journalRef.get();

      if (!journalSnapshot.exists) {
        throw Exception('Journal no longer exists.');
      }

      await journalRef.update({
        'collaborators': FieldValue.arrayUnion([senderId]),
      });

      await FirebaseFirestore.instance
          .collection('collaborationRequests')
          .doc(requestId)
          .update({
            'status': 'accepted',
            'respondedAt': FieldValue.serverTimestamp(),
          });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Collaboration request accepted.'),
            backgroundColor: AppColors.primaryDark,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to accept request: $e'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    }
  }

  // ============================================================
  // REJECT REQUEST
  // LOGIC SAME
  // ============================================================

  Future<void> rejectRequest(BuildContext context, String requestId) async {
    try {
      await FirebaseFirestore.instance
          .collection('collaborationRequests')
          .doc(requestId)
          .update({
            'status': 'rejected',
            'respondedAt': FieldValue.serverTimestamp(),
          });

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Collaboration request rejected.'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to reject request: $e'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final background = isDark ? AppColors.backgroundDark : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark ? AppColors.borderDark : AppColors.border;

    final primaryColor = isDark ? AppColors.accent : AppColors.primary;

    final softAccent = isDark ? AppColors.borderDark : AppColors.softAccent;

    return Scaffold(
      backgroundColor: background,

      // ========================================================
      // APP BAR
      // ========================================================
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,

        titleSpacing: 20,

        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'COLLABORATION',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
                color: secondaryColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Requests',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ],
        ),

        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Navigator.pop(context);
              },
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: textColor,
                  size: 21,
                ),
              ),
            ),
          ),
        ],
      ),

      // ========================================================
      // REQUESTS STREAM
      // LOGIC SAME
      // ========================================================
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('collaborationRequests')
            .where('receiverId', isEqualTo: userId)
            .where('status', isEqualTo: 'pending')
            .snapshots(),

        builder: (context, snapshot) {
          // ----------------------------------------------------
          // LOADING
          // ----------------------------------------------------

          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildLoadingState(context, cardColor, secondaryColor);
          }

          // ----------------------------------------------------
          // ERROR
          // ----------------------------------------------------

          if (snapshot.hasError) {
            return _buildErrorState(
              context,
              cardColor,
              textColor,
              secondaryColor,
              borderColor,
            );
          }

          // ----------------------------------------------------
          // EMPTY
          // ----------------------------------------------------

          final requests = snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return _buildEmptyState(
              context,
              cardColor,
              textColor,
              secondaryColor,
              borderColor,
              primaryColor,
            );
          }

          // ----------------------------------------------------
          // REQUEST LIST
          // ----------------------------------------------------

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final requestDoc = requests[index];

              final request = requestDoc.data() as Map<String, dynamic>;

              return RequestCard(
                requestId: requestDoc.id,
                request: request,
                cardColor: cardColor,
                textColor: textColor,
                secondaryColor: secondaryColor,
                borderColor: borderColor,
                primaryColor: primaryColor,
                softAccent: softAccent,
                onAccept: () {
                  acceptRequest(context, requestDoc.id, request);
                },
                onReject: () {
                  rejectRequest(context, requestDoc.id);
                },
              );
            },
          );
        },
      ),
    );
  }

  // ============================================================
  // LOADING STATE
  // ============================================================

  Widget _buildLoadingState(
    BuildContext context,
    Color cardColor,
    Color secondaryColor,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: secondaryColor.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: secondaryColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                height: 52,
                decoration: BoxDecoration(
                  color: secondaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // ERROR STATE
  // ============================================================

  Widget _buildErrorState(
    BuildContext context,
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color borderColor,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Container(
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: secondaryColor.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: secondaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Something went wrong',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                'Unable to load collaboration requests.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: secondaryColor),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState(
    BuildContext context,
    Color cardColor,
    Color textColor,
    Color secondaryColor,
    Color borderColor,
    Color primaryColor,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 78,
                height: 78,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.people_outline_rounded,
                  size: 35,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'No collaboration requests',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'When someone wants to collaborate '
                'on one of your journals, their request '
                'will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: secondaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================================================================
// REQUEST CARD
// ==================================================================

class RequestCard extends StatelessWidget {
  final String requestId;
  final Map<String, dynamic> request;

  final Color cardColor;
  final Color textColor;
  final Color secondaryColor;
  final Color borderColor;
  final Color primaryColor;
  final Color softAccent;

  final VoidCallback onAccept;
  final VoidCallback onReject;

  const RequestCard({
    super.key,
    required this.requestId,
    required this.request,
    required this.cardColor,
    required this.textColor,
    required this.secondaryColor,
    required this.borderColor,
    required this.primaryColor,
    required this.softAccent,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final senderName = request['senderName']?.toString() ?? 'Unknown User';

    final journalTitle =
        request['journalTitle']?.toString() ?? 'Untitled Journal';

    return Container(
      margin: const EdgeInsets.only(bottom: 17),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ==================================================
            // USER ROW
            // ==================================================
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: softAccent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: primaryColor,
                    size: 25,
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        senderName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'wants to collaborate with you',
                        style: TextStyle(fontSize: 12.5, color: secondaryColor),
                      ),
                    ],
                  ),
                ),

                // Pending badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: softAccent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Pending',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: primaryColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ==================================================
            // JOURNAL SECTION
            // ==================================================
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: softAccent.withOpacity(0.55),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.menu_book_outlined,
                      size: 19,
                      color: primaryColor,
                    ),
                  ),

                  const SizedBox(width: 11),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'JOURNAL',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          journalTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ==================================================
            // INFO TEXT
            // ==================================================
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.edit_note_rounded, size: 18, color: secondaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Accepting this request will allow '
                    'the collaborator to edit this journal.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: secondaryColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ==================================================
            // ACTION BUTTONS
            // ==================================================
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 45,
                    child: OutlinedButton(
                      onPressed: onReject,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: secondaryColor,
                        side: BorderSide(color: borderColor, width: 1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Reject',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: SizedBox(
                    height: 45,
                    child: ElevatedButton(
                      onPressed: onAccept,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Accept',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
