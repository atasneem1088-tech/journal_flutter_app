import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme_controller.dart';
import 'follow_requests_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({
    super.key,
  });

  @override
  State<NotificationsPage> createState() =>
      _NotificationsPageState();
}

class _NotificationsPageState
    extends State<NotificationsPage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ------------------------------------------------------------
  // MARK ONE NOTIFICATION AS READ
  // ------------------------------------------------------------

  Future<void> _markAsRead(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    try {
      final data = doc.data();

      if (data == null) return;

      final isRead =
          data['isRead'] == true;

      if (isRead) return;

      await doc.reference.update({
        'isRead': true,
      });
    } catch (e) {
      debugPrint(
        'Mark notification read error: $e',
      );
    }
  }

  // ------------------------------------------------------------
  // MARK ALL AS READ
  // ------------------------------------------------------------

  Future<void> _markAllAsRead(
    List<
            QueryDocumentSnapshot<
                Map<String, dynamic>>>
        notifications,
  ) async {
    final unreadNotifications =
        notifications.where(
      (doc) {
        final data = doc.data();
        return data['isRead'] != true;
      },
    ).toList();

    if (unreadNotifications.isEmpty) {
      return;
    }

    try {
      final batch =
          _firestore.batch();

      for (final doc
          in unreadNotifications) {
        batch.update(
          doc.reference,
          {
            'isRead': true,
          },
        );
      }

      await batch.commit();

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'All notifications marked as read.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'Mark all notifications error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to update notifications.',
          ),
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // DELETE NOTIFICATION
  // ------------------------------------------------------------

  Future<void> _deleteNotification(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    try {
      await doc.reference.delete();
    } catch (e) {
      debugPrint(
        'Delete notification error: $e',
      );
    }
  }

  // ------------------------------------------------------------
  // NOTIFICATION ICON
  // ------------------------------------------------------------

  IconData _getNotificationIcon(
    String type,
  ) {
    switch (type) {
      case 'follow_request':
        return Icons.person_add_alt_1_rounded;

      case 'follow_accepted':
        return Icons.people_alt_rounded;

      case 'like':
        return Icons.favorite_rounded;

      case 'comment':
        return Icons.chat_bubble_rounded;

      case 'collaboration':
        return Icons.group_rounded;

      default:
        return Icons.notifications_rounded;
    }
  }

  // ------------------------------------------------------------
  // NOTIFICATION TITLE
  // ------------------------------------------------------------

  String _getNotificationTitle(
    Map<String, dynamic> data,
  ) {
    final type =
        data['type']?.toString();

    final senderName =
        data['senderName']
                ?.toString()
                .trim()
                .isNotEmpty ==
            true
        ? data['senderName']
            .toString()
            .trim()
        : 'Someone';

    switch (type) {
      case 'follow_request':
        return '$senderName wants to follow you';

      case 'follow_accepted':
        return '$senderName accepted your follow request';

      case 'like':
        return '$senderName liked your journal';

      case 'comment':
        return '$senderName commented on your journal';

      case 'collaboration':
        return '$senderName sent you a collaboration request';

      default:
        return 'New notification';
    }
  }

  // ------------------------------------------------------------
  // NOTIFICATION SUBTITLE
  // ------------------------------------------------------------

  String _getNotificationSubtitle(
    Map<String, dynamic> data,
  ) {
    final type =
        data['type']?.toString();

    switch (type) {
      case 'follow_request':
        return 'Open Follow Requests to respond.';

      case 'follow_accepted':
        return 'You are now connected.';

      case 'like':
        return 'Someone interacted with your journal.';

      case 'comment':
        return 'Someone left a comment on your journal.';

      case 'collaboration':
        return 'You have a new collaboration request.';

      default:
        return 'You have a new notification.';
    }
  }

  // ------------------------------------------------------------
  // FORMAT TIME
  // ------------------------------------------------------------

  String _formatTime(
    dynamic timestamp,
  ) {
    if (timestamp is! Timestamp) {
      return 'Just now';
    }

    final date =
        timestamp.toDate();

    final now =
        DateTime.now();

    final difference =
        now.difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    }

    if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    }

    return '${date.day}/${date.month}/${date.year}';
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
        radius: 27,
        backgroundColor:
            backgroundColor,
        backgroundImage:
            NetworkImage(
          imageUrl,
        ),
      );
    }

    return CircleAvatar(
      radius: 27,
      backgroundColor:
          backgroundColor,
      child: Icon(
        Icons.person_outline_rounded,
        color: iconColor,
        size: 27,
      ),
    );
  }

  // ------------------------------------------------------------
  // OPEN NOTIFICATION
  // ------------------------------------------------------------

  Future<void> _openNotification(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data();

    if (data == null) return;

    await _markAsRead(doc);

    if (!mounted) return;

    final type =
        data['type']?.toString();

    if (type == 'follow_request') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              const FollowRequestsPage(),
        ),
      );

      return;
    }

    // For other notification types,
    // we only mark them as read for now.
  }

  // ------------------------------------------------------------
  // NOTIFICATION CARD
  // ------------------------------------------------------------

  Widget _notificationCard({
    required DocumentSnapshot<
            Map<String, dynamic>>
        doc,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
    required Color secondaryColor,
    required Color primaryColor,
    required Color softAccentColor,
  }) {
    final data =
        doc.data() ?? {};

    final isRead =
        data['isRead'] == true;

    final type =
        data['type']?.toString() ?? '';

    final imageUrl =
        data['senderImage']
            ?.toString();

    final timestamp =
        data['createdAt'];

    return Dismissible(
      key: Key(doc.id),
      direction:
          DismissDirection.endToStart,
      onDismissed: (_) {
        _deleteNotification(doc);
      },
      background: Container(
        margin:
            const EdgeInsets.only(
          bottom: 10,
        ),
        alignment:
            Alignment.centerRight,
        padding:
            const EdgeInsets.only(
          right: 20,
        ),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius:
              BorderRadius.circular(
            18,
          ),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
        ),
      ),
      child: InkWell(
        onTap: () {
          _openNotification(doc);
        },
        borderRadius:
            BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          margin:
              const EdgeInsets.only(
            bottom: 10,
          ),
          padding:
              const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isRead
                ? cardColor
                : Color.alphaBlend(
                    primaryColor
                        .withValues(
                      alpha: 0.06,
                    ),
                    cardColor,
                  ),
            borderRadius:
                BorderRadius.circular(
              18,
            ),
            border: Border.all(
              color: isRead
                  ? borderColor
                  : primaryColor
                      .withValues(
                    alpha: 0.30,
                  ),
            ),
          ),
          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior:
                    Clip.none,
                children: [
                  _profileImage(
                    imageUrl:
                        imageUrl,
                    backgroundColor:
                        softAccentColor,
                    iconColor:
                        primaryColor,
                  ),

                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration:
                          BoxDecoration(
                        color:
                            primaryColor,
                        shape:
                            BoxShape.circle,
                        border:
                            Border.all(
                          color:
                              cardColor,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        _getNotificationIcon(
                          type,
                        ),
                        size: 12,
                        color:
                            Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(
                width: 14,
              ),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,
                  children: [
                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Expanded(
                          child: Text(
                            _getNotificationTitle(
                              data,
                            ),
                            style:
                                TextStyle(
                              color:
                                  textColor,
                              fontSize:
                                  14,
                              fontWeight:
                                  isRead
                                      ? FontWeight.w600
                                      : FontWeight.w700,
                              height:
                                  1.3,
                            ),
                          ),
                        ),

                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin:
                                const EdgeInsets
                                    .only(
                              left: 8,
                              top: 5,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  primaryColor,
                              shape:
                                  BoxShape.circle,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(
                      height: 5,
                    ),

                    Text(
                      _getNotificationSubtitle(
                        data,
                      ),
                      style: TextStyle(
                        color:
                            secondaryColor,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),

                    const SizedBox(
                      height: 7,
                    ),

                    Text(
                      _formatTime(
                        timestamp,
                      ),
                      style: TextStyle(
                        color:
                            secondaryColor,
                        fontSize: 11,
                        fontWeight:
                            FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
    final currentUser =
        _auth.currentUser;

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

    if (currentUser == null) {
      return Scaffold(
        backgroundColor:
            backgroundColor,
        appBar: AppBar(
          backgroundColor:
              backgroundColor,
          elevation: 0,
          title: Text(
            'Notifications',
            style: TextStyle(
              color: textColor,
              fontWeight:
                  FontWeight.w700,
            ),
          ),
        ),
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
          'Notifications',
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight:
                FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          StreamBuilder<
              QuerySnapshot<
                  Map<String, dynamic>>>(
            stream: _firestore
                .collection('users')
                .doc(currentUser.uid)
                .collection(
                  'notifications',
                )
                .snapshots(),
            builder: (
              context,
              snapshot,
            ) {
              final docs =
                  snapshot.data?.docs ??
                      [];

              final hasUnread =
                  docs.any(
                (doc) {
                  final data =
                      doc.data();
                  return data['isRead'] !=
                      true;
                },
              );

              if (!hasUnread) {
                return const SizedBox(
                  width: 8,
                );
              }

              return IconButton(
                tooltip:
                    'Mark all as read',
                onPressed: () {
                  _markAllAsRead(
                    docs,
                  );
                },
                icon: Icon(
                  Icons.done_all_rounded,
                  color: primaryColor,
                  size: 22,
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<
          QuerySnapshot<
              Map<String, dynamic>>>(
        stream: _firestore
            .collection('users')
            .doc(currentUser.uid)
            .collection(
              'notifications',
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
                  'Unable to load notifications.\n\n'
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
                color:
                    primaryColor,
              ),
            );
          }

          final notifications =
              snapshot.data?.docs ?? [];

          if (notifications.isEmpty) {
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
              child: ListView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(
                    height: 140,
                  ),
                  Icon(
                    Icons
                        .notifications_none_rounded,
                    size: 58,
                    color:
                        secondaryColor,
                  ),
                  const SizedBox(
                    height: 16,
                  ),
                  Center(
                    child: Text(
                      'No notifications',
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
                        'Your notifications will appear here.',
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
            child: ListView.builder(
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
                  notifications.length,
              itemBuilder:
                  (context, index) {
                final doc =
                    notifications[index];

                return _notificationCard(
                  doc: doc,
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
            ),
          );
        },
      ),
    );
  }
}