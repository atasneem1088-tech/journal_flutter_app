
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CollaborationRequestPage extends StatelessWidget {
  final String userId;

  const CollaborationRequestPage({
    super.key,
    required this.userId,
  });

  // =========================================================
  // ACCEPT REQUEST
  // =========================================================

  Future<void> acceptRequest(
    BuildContext context,
    String requestId,
    Map<String, dynamic> request,
  ) async {
    final firestore = FirebaseFirestore.instance;

    final String journalId =
        request['journalId']?.toString() ?? '';

    final String senderId =
        request['senderId']?.toString() ?? '';

    if (journalId.isEmpty || senderId.isEmpty) {
      return;
    }

    try {
      // =====================================================
      // CHECK JOURNAL
      // =====================================================

      final journalRef = firestore
          .collection('journals')
          .doc(journalId);

      final journalDoc = await journalRef.get();

      if (!journalDoc.exists) {
        throw Exception('Journal not found.');
      }

      // =====================================================
      // ADD COLLABORATOR
      // =====================================================

      await journalRef.update({
        'collaborators': FieldValue.arrayUnion([
          senderId,
        ]),
      });

      // =====================================================
      // UPDATE REQUEST STATUS
      // =====================================================

      await firestore
          .collection('collaborationRequests')
          .doc(requestId)
          .update({
        'status': 'accepted',
        'respondedAt':
            FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Collaboration request accepted.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error accepting request: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // REJECT REQUEST
  // =========================================================

  Future<void> rejectRequest(
    BuildContext context,
    String requestId,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('collaborationRequests')
          .doc(requestId)
          .update({
        'status': 'rejected',
        'respondedAt':
            FieldValue.serverTimestamp(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Collaboration request rejected.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error rejecting request: $e',
          ),
        ),
      );
    }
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
          'Collaboration Requests',
          style: TextStyle(
            color: Color(0xFF26352C),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('collaborationRequests')
            .where(
              'receiverId',
              isEqualTo: userId,
            )
            .where(
              'status',
              isEqualTo: 'pending',
            )
            .snapshots(),

        builder: (context, snapshot) {
          // =================================================
          // LOADING
          // =================================================

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF176B3A),
              ),
            );
          }

          // =================================================
          // ERROR
          // =================================================

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Text(
                  'Something went wrong.\n\n'
                  '${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.redAccent,
                  ),
                ),
              ),
            );
          }

          // =================================================
          // REQUESTS
          // =================================================

          final requests =
              snapshot.data?.docs ?? [];

          // =================================================
          // EMPTY
          // =================================================

          if (requests.isEmpty) {
            return _emptyState();
          }

          // =================================================
          // REQUEST LIST
          // =================================================

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              20,
              15,
              20,
              30,
            ),
            itemCount: requests.length,

            separatorBuilder: (_, __) =>
                const SizedBox(height: 14),

            itemBuilder: (context, index) {
              final document = requests[index];

              final request = document.data();

              return RequestCard(
                request: request,

                onAccept: () {
                  acceptRequest(
                    context,
                    document.id,
                    request,
                  );
                },

                onReject: () {
                  rejectRequest(
                    context,
                    document.id,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // =========================================================
  // EMPTY STATE
  // =========================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              height: 90,
              width: 90,

              decoration: const BoxDecoration(
                color: Color(0xFFE5F1E6),
                shape: BoxShape.circle,
              ),

              child: const Icon(
                Icons.group_outlined,
                color: Color(0xFF176B3A),
                size: 42,
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'No collaboration requests',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF26352C),
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'When someone wants to collaborate\n'
              'on your journal, the request will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Color(0xFF7A857D),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===========================================================
// REQUEST CARD
// ===========================================================

class RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;

  final VoidCallback onAccept;
  final VoidCallback onReject;

  const RequestCard({
    super.key,
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final String senderName =
        request['senderName']?.toString() ??
            'Someone';

    final String journalTitle =
        request['journalTitle']?.toString() ??
            'Journal';

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE2EAE3),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          // =================================================
          // USER
          // =================================================

          Row(
            children: [
              Container(
                height: 48,
                width: 48,

                decoration: BoxDecoration(
                  color: const Color(0xFFE4F0E5),
                  borderRadius:
                      BorderRadius.circular(14),
                ),

                child: const Icon(
                  Icons.person_outline,
                  color: Color(0xFF176B3A),
                  size: 24,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      senderName,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Color(0xFF26352C),
                      ),
                    ),

                    const SizedBox(height: 4),

                    const Text(
                      'Wants to collaborate with you',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            Color(0xFF7A857D),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),

                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5E8),
                  borderRadius:
                      BorderRadius.circular(8),
                ),

                child: const Text(
                  'Pending',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        Color(0xFF657068),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          // =================================================
          // JOURNAL
          // =================================================

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),

            decoration: BoxDecoration(
              color: const Color(0xFFF5F8F4),
              borderRadius:
                  BorderRadius.circular(13),
            ),

            child: Row(
              children: [
                Container(
                  height: 36,
                  width: 36,

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(10),
                  ),

                  child: const Icon(
                    Icons.menu_book_outlined,
                    color:
                        Color(0xFF176B3A),
                    size: 19,
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      const Text(
                        'Journal',
                        style: TextStyle(
                          fontSize: 10,
                          color:
                              Color(0xFF7A857D),
                        ),
                      ),

                      const SizedBox(height: 2),

                      Text(
                        journalTitle,
                        maxLines: 2,
                        overflow:
                            TextOverflow.ellipsis,

                        style: const TextStyle(
                          fontSize: 13,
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

          const SizedBox(height: 15),

          // =================================================
          // INFO
          // =================================================

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),

            decoration: BoxDecoration(
              color: const Color(0xFFE8F3E9),
              borderRadius:
                  BorderRadius.circular(11),
            ),

            child: const Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Icon(
                  Icons.info_outline,
                  size: 17,
                  color: Color(0xFF176B3A),
                ),

                SizedBox(width: 8),

                Expanded(
                  child: Text(
                    'Accepting this request will allow this '
                    'user to edit your journal.',
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color:
                          Color(0xFF536057),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          // =================================================
          // BUTTONS
          // =================================================

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,

                  style:
                      OutlinedButton.styleFrom(
                    foregroundColor:
                        const Color(0xFFB54848),

                    side: const BorderSide(
                      color:
                          Color(0xFFE0B4B4),
                    ),

                    padding:
                        const EdgeInsets
                            .symmetric(
                      vertical: 12,
                    ),

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                  ),

                  child: const Row(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [
                      Icon(
                        Icons.close,
                        size: 17,
                      ),

                      SizedBox(width: 5),

                      Text('Reject'),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: ElevatedButton(
                  onPressed: onAccept,

                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF176B3A),

                    foregroundColor:
                        Colors.white,

                    elevation: 0,

                    padding:
                        const EdgeInsets
                            .symmetric(
                      vertical: 12,
                    ),

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(
                        12,
                      ),
                    ),
                  ),

                  child: const Row(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [
                      Icon(
                        Icons.check,
                        size: 17,
                      ),

                      SizedBox(width: 5),

                      Text('Accept'),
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
}

