import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme_controller.dart';

class FollowRequestsPage extends StatefulWidget {
  const FollowRequestsPage({
    super.key,
  });

  @override
  State<FollowRequestsPage> createState() =>
      _FollowRequestsPageState();
}

class _FollowRequestsPageState
    extends State<FollowRequestsPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  bool _isProcessing = false;

  // ------------------------------------------------------------
  // ACCEPT FOLLOW REQUEST
  // ------------------------------------------------------------

  Future<void> _acceptRequest(
    String requestId,
    Map<String, dynamic> requestData,
  ) async {
    if (_isProcessing) return;

    final currentUser = _auth.currentUser;

    if (currentUser == null) return;

    final senderId =
        requestData['senderId']?.toString();

    if (senderId == null ||
        senderId.isEmpty) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      final receiverRef = _firestore
          .collection('users')
          .doc(currentUser.uid);

      final senderRef = _firestore
          .collection('users')
          .doc(senderId);

      final followerRef = receiverRef
          .collection('followers')
          .doc(senderId);

      final followingRef = senderRef
          .collection('following')
          .doc(currentUser.uid);

      final senderName =
          requestData['senderName']
              ?.toString() ??
          'User';

      final receiverDoc =
          await receiverRef.get();

      final receiverData =
          receiverDoc.data();

      final receiverName =
          receiverData?['name']
              ?.toString() ??
          'User';

      await _firestore.runTransaction(
        (transaction) async {
          // ----------------------------------------------------
          // CREATE FOLLOWER RELATIONSHIP
          // ----------------------------------------------------

          transaction.set(
            followerRef,
            {
              'userId': senderId,
              'createdAt':
                  FieldValue.serverTimestamp(),
            },
          );

          // ----------------------------------------------------
          // CREATE FOLLOWING RELATIONSHIP
          // ----------------------------------------------------

          transaction.set(
            followingRef,
            {
              'userId': currentUser.uid,
              'createdAt':
                  FieldValue.serverTimestamp(),
            },
          );

          // ----------------------------------------------------
          // INCREASE RECEIVER FOLLOWERS
          // ----------------------------------------------------

          transaction.set(
            receiverRef,
            {
              'followersCount':
                  FieldValue.increment(1),
            },
            SetOptions(
              merge: true,
            ),
          );

          // ----------------------------------------------------
          // INCREASE SENDER FOLLOWING
          // ----------------------------------------------------

          transaction.set(
            senderRef,
            {
              'followingCount':
                  FieldValue.increment(1),
            },
            SetOptions(
              merge: true,
            ),
          );

          // ----------------------------------------------------
          // MARK REQUEST ACCEPTED
          // ----------------------------------------------------

          final requestRef = _firestore
              .collection('followRequests')
              .doc(requestId);

          transaction.update(
            requestRef,
            {
              'status': 'accepted',
              'respondedAt':
                  FieldValue.serverTimestamp(),
            },
          );
        },
      );

      // --------------------------------------------------------
      // SEND ACCEPTED NOTIFICATION TO SENDER
      // --------------------------------------------------------

      await senderRef
          .collection('notifications')
          .add({
        'type': 'follow_accepted',
        'senderId': currentUser.uid,
        'senderName': receiverName,
        'requestId': requestId,
        'isRead': false,
        'createdAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            '$senderName is now following you.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'Accept follow request error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to accept follow request.',
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });
    }
  }

  // ------------------------------------------------------------
  // DECLINE FOLLOW REQUEST
  // ------------------------------------------------------------

  Future<void> _declineRequest(
    String requestId,
    Map<String, dynamic> requestData,
  ) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _firestore
          .collection('followRequests')
          .doc(requestId)
          .update({
        'status': 'declined',
        'respondedAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Follow request declined.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'Decline follow request error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to decline follow request.',
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });
    }
  }

  // ------------------------------------------------------------
  // PROFILE IMAGE
  // ------------------------------------------------------------

  Widget _profileImage({
    required String? imageUrl,
    required Color backgroundColor,
    required Color iconColor,
  }) {
    if (imageUrl != null &&
        imageUrl.trim().isNotEmpty) {
      return CircleAvatar(
        radius: 28,
        backgroundColor:
            backgroundColor,
        backgroundImage:
            NetworkImage(
          imageUrl,
        ),
      );
    }

    return CircleAvatar(
      radius: 28,
      backgroundColor:
          backgroundColor,
      child: Icon(
        Icons.person_outline_rounded,
        color: iconColor,
        size: 28,
      ),
    );
  }

  // ------------------------------------------------------------
  // REQUEST CARD
  // ------------------------------------------------------------

  Widget _requestCard({
    required String requestId,
    required Map<String, dynamic> data,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryColor,
    required Color primaryColor,
    required Color softAccentColor,
  }) {
    final senderName =
        data['senderName']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? data['senderName']
            .toString()
            .trim()
        : 'User';

    final senderImage =
        data['senderImage']
            ?.toString();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      padding: const EdgeInsets.all(
        16,
      ),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius:
            BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _profileImage(
                imageUrl: senderImage,
                backgroundColor:
                    softAccentColor,
                iconColor:
                    primaryColor,
              ),

              const SizedBox(
                width: 14,
              ),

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
                      style: TextStyle(
                        color: textColor,
                        fontSize: 16,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    const SizedBox(
                      height: 4,
                    ),

                    Text(
                      'wants to follow you',
                      style: TextStyle(
                        color:
                            secondaryColor,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 14,
          ),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _isProcessing
                          ? null
                          : () {
                              _declineRequest(
                                requestId,
                                data,
                              );
                            },
                  style:
                      OutlinedButton.styleFrom(
                    minimumSize:
                        const Size(
                      0,
                      44,
                    ),
                    foregroundColor:
                        textColor,
                    side:
                        BorderSide(
                      color:
                          borderColor,
                    ),
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius
                              .circular(
                        12,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Decline',
                    style:
                        TextStyle(
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                width: 10,
              ),

              Expanded(
                child: ElevatedButton(
                  onPressed:
                      _isProcessing
                          ? null
                          : () {
                              _acceptRequest(
                                requestId,
                                data,
                              );
                            },
                  style:
                      ElevatedButton.styleFrom(
                    minimumSize:
                        const Size(
                      0,
                      44,
                    ),
                    backgroundColor:
                        primaryColor,
                    foregroundColor:
                        Colors.white,
                    elevation: 0,
                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius
                              .circular(
                        12,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Accept',
                    style:
                        TextStyle(
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(
    BuildContext context,
  ) {
    final isDark =
        Theme.of(context)
                .brightness ==
            Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark
        ? AppColors.mainTextDark
        : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark
        ? AppColors.borderDark
        : AppColors.border;

    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primary;

    final softAccentColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.softAccent;

    final currentUser =
        _auth.currentUser;

    if (currentUser == null) {
      return Scaffold(
        backgroundColor:
            backgroundColor,
        body: Center(
          child: Text(
            'Please login first.',
            style: TextStyle(
              color: textColor,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          backgroundColor,
      appBar: AppBar(
        backgroundColor:
            backgroundColor,
        elevation: 0,
        surfaceTintColor:
            Colors.transparent,
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: Icon(
            Icons.arrow_back_rounded,
            color: textColor,
          ),
        ),
        title: Text(
          'Follow Requests',
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight:
                FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<
          QuerySnapshot<
              Map<String, dynamic>>>(
        stream: _firestore
            .collection(
              'followRequests',
            )
            .where(
              'receiverId',
              isEqualTo:
                  currentUser.uid,
            )
            .where(
              'status',
              isEqualTo: 'pending',
            )
            .orderBy(
              'createdAt',
              descending: true,
            )
            .snapshots(),
        builder: (
          context,
          snapshot,
        ) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding:
                    const EdgeInsets.all(
                  24,
                ),
                child: Text(
                  'Unable to load follow requests.\n\n'
                  'If Firebase asks for an index, '
                  'open the Firebase Console link '
                  'shown in the debug console and create the index.',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    color:
                        secondaryColor,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child:
                  CircularProgressIndicator(
                color: primaryColor,
              ),
            );
          }

          final requests =
              snapshot.data?.docs ?? [];

          if (requests.isEmpty) {
            return RefreshIndicator(
              color: primaryColor,
              backgroundColor:
                  cardColor,
              onRefresh: () async {
                await Future.delayed(
                  const Duration(
                    milliseconds: 300,
                  ),
                );
              },
              child:
                  ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(
                    height: 140,
                  ),
                  Icon(
                    Icons
                        .person_add_alt_1_rounded,
                    size: 56,
                    color:
                        secondaryColor,
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Center(
                    child: Text(
                      'No follow requests',
                      style:
                          TextStyle(
                        color:
                            textColor,
                        fontSize: 18,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 8,
                  ),
                  Center(
                    child: Padding(
                      padding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 40,
                      ),
                      child: Text(
                        'When someone wants to follow you, '
                        'their request will appear here.',
                        textAlign:
                            TextAlign.center,
                        style:
                            TextStyle(
                          color:
                              secondaryColor,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            physics:
                const AlwaysScrollableScrollPhysics(),
            padding:
                const EdgeInsets.fromLTRB(
              20,
              16,
              20,
              32,
            ),
            itemCount:
                requests.length,
            itemBuilder:
                (context, index) {
              final doc =
                  requests[index];

              final data =
                  doc.data();

              return _requestCard(
                requestId: doc.id,
                data: data,
                cardColor:
                    cardColor,
                borderColor:
                    borderColor,
                textColor:
                    textColor,
                secondaryColor:
                    secondaryColor,
                primaryColor:
                    primaryColor,
                softAccentColor:
                    softAccentColor,
              );
            },
          );
        },
      ),
    );
  }
}