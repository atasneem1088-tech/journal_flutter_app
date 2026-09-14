import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_theme_controller.dart';
import 'followers_page.dart';
import 'following_page.dart';

class UserProfilePage extends StatefulWidget {
  final String userId;
  final String? userName;
  final String? userImage;

  const UserProfilePage({
    super.key,
    required this.userId,
    this.userName,
    this.userImage,
  });

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  Map<String, dynamic>? userData;

  bool isLoading = true;
  bool isFollowing = false;
  bool isRequestPending = false;
  bool isFollowLoading = false;

  int followersCount = 0;
  int followingCount = 0;
  int journalsCount = 0;

  String? _requestId;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // ------------------------------------------------------------
  // LOAD PROFILE
  // ------------------------------------------------------------

  Future<void> _loadProfile() async {
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(widget.userId)
          .get();

      if (userDoc.exists) {
        userData = userDoc.data();

        followersCount =
            (userData?['followersCount'] as num?)
                    ?.toInt() ??
                0;

        followingCount =
            (userData?['followingCount'] as num?)
                    ?.toInt() ??
                0;
      }

      final journalsSnapshot = await _firestore
          .collection('journals')
          .where(
            'userId',
            isEqualTo: widget.userId,
          )
          .get();

      journalsCount = journalsSnapshot.docs.length;

      final currentUser = _auth.currentUser;

      if (currentUser != null &&
          currentUser.uid != widget.userId) {
        // ------------------------------------------------------
        // CHECK FOLLOWING
        // ------------------------------------------------------

        final followingDoc = await _firestore
            .collection('users')
            .doc(widget.userId)
            .collection('followers')
            .doc(currentUser.uid)
            .get();

        isFollowing = followingDoc.exists;

        // ------------------------------------------------------
        // CHECK FOLLOW REQUEST
        // ------------------------------------------------------

        _requestId =
            '${currentUser.uid}_${widget.userId}';

        final requestDoc = await _firestore
            .collection('followRequests')
            .doc(_requestId)
            .get();

        if (requestDoc.exists) {
          final requestData = requestDoc.data();

          final status =
              requestData?['status']?.toString();

          isRequestPending =
              status == 'pending';
        }
      }

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      debugPrint(
        'Error loading user profile: $e',
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to load profile.',
          ),
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // SEND FOLLOW REQUEST
  // ------------------------------------------------------------

  Future<void> _sendFollowRequest() async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return;
    }

    if (currentUser.uid == widget.userId) {
      return;
    }

    if (isFollowLoading ||
        isFollowing ||
        isRequestPending) {
      return;
    }

    setState(() {
      isFollowLoading = true;
    });

    try {
      final senderDoc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .get();

      final senderData =
          senderDoc.data();

      final senderName =
          senderData?['name']?.toString().trim();

      final receiverName =
          _getUserName();

      final requestId =
          '${currentUser.uid}_${widget.userId}';

      _requestId = requestId;

      // --------------------------------------------------------
      // CREATE FOLLOW REQUEST
      // --------------------------------------------------------

      await _firestore
          .collection('followRequests')
          .doc(requestId)
          .set({
        'senderId': currentUser.uid,
        'senderName':
            senderName?.isNotEmpty == true
                ? senderName
                : 'User',
        'senderImage':
            senderData?['profileImage'],
        'receiverId': widget.userId,
        'receiverName': receiverName,
        'status': 'pending',
        'createdAt':
            FieldValue.serverTimestamp(),
      });

      // --------------------------------------------------------
      // CREATE NOTIFICATION
      // --------------------------------------------------------

      await _firestore
          .collection('users')
          .doc(widget.userId)
          .collection('notifications')
          .add({
        'type': 'follow_request',
        'senderId': currentUser.uid,
        'senderName':
            senderName?.isNotEmpty == true
                ? senderName
                : 'User',
        'senderImage':
            senderData?['profileImage'],
        'requestId': requestId,
        'isRead': false,
        'createdAt':
            FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        isRequestPending = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Follow request sent.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'Send follow request error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to send follow request.',
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        isFollowLoading = false;
      });
    }
  }

  // ------------------------------------------------------------
  // CANCEL FOLLOW REQUEST
  // ------------------------------------------------------------

  Future<void> _cancelFollowRequest() async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return;
    }

    if (isFollowLoading ||
        !isRequestPending) {
      return;
    }

    setState(() {
      isFollowLoading = true;
    });

    try {
      final requestId =
          _requestId ??
              '${currentUser.uid}_${widget.userId}';

      await _firestore
          .collection('followRequests')
          .doc(requestId)
          .delete();

      // --------------------------------------------------------
      // DELETE FOLLOW REQUEST NOTIFICATIONS
      // --------------------------------------------------------

      final notificationsSnapshot =
          await _firestore
              .collection('users')
              .doc(widget.userId)
              .collection('notifications')
              .where(
                'requestId',
                isEqualTo: requestId,
              )
              .get();

      for (final doc
          in notificationsSnapshot.docs) {
        await doc.reference.delete();
      }

      if (!mounted) return;

      setState(() {
        isRequestPending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Follow request cancelled.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'Cancel follow request error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to cancel follow request.',
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        isFollowLoading = false;
      });
    }
  }

  // ------------------------------------------------------------
  // UNFOLLOW
  // ------------------------------------------------------------

  Future<void> _unfollow() async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return;
    }

    if (currentUser.uid == widget.userId) {
      return;
    }

    if (isFollowLoading ||
        !isFollowing) {
      return;
    }

    setState(() {
      isFollowLoading = true;
    });

    try {
      final currentUserRef =
          _firestore
              .collection('users')
              .doc(currentUser.uid);

      final targetUserRef =
          _firestore
              .collection('users')
              .doc(widget.userId);

      final followerRef = targetUserRef
          .collection('followers')
          .doc(currentUser.uid);

      final followingRef = currentUserRef
          .collection('following')
          .doc(widget.userId);

      await _firestore.runTransaction(
        (transaction) async {
          final followerSnapshot =
              await transaction.get(
            followerRef,
          );

          if (!followerSnapshot.exists) {
            return;
          }

          transaction.delete(
            followerRef,
          );

          transaction.delete(
            followingRef,
          );

          transaction.set(
            currentUserRef,
            {
              'followingCount':
                  FieldValue.increment(-1),
            },
            SetOptions(
              merge: true,
            ),
          );

          transaction.set(
            targetUserRef,
            {
              'followersCount':
                  FieldValue.increment(-1),
            },
            SetOptions(
              merge: true,
            ),
          );
        },
      );

      if (!mounted) return;

      setState(() {
        isFollowing = false;

        if (followersCount > 0) {
          followersCount--;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unfollowed successfully.',
          ),
        ),
      );
    } catch (e) {
      debugPrint(
        'Unfollow error: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to unfollow user.',
          ),
        ),
      );
    } finally {
      if (!mounted) return;

      setState(() {
        isFollowLoading = false;
      });
    }
  }

  // ------------------------------------------------------------
  // FOLLOW BUTTON ACTION
  // ------------------------------------------------------------

  Future<void> _handleFollowButton() async {
    if (isFollowing) {
      await _showUnfollowDialog();
      return;
    }

    if (isRequestPending) {
      await _showCancelRequestDialog();
      return;
    }

    await _sendFollowRequest();
  }

  // ------------------------------------------------------------
  // UNFOLLOW CONFIRMATION
  // ------------------------------------------------------------

  Future<void> _showUnfollowDialog() async {
    final result =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark =
            Theme.of(dialogContext)
                    .brightness ==
                Brightness.dark;

        final backgroundColor = isDark
            ? AppColors.inputBackgroundDark
            : AppColors.inputBackground;

        final textColor = isDark
            ? AppColors.mainTextDark
            : AppColors.mainText;

        final secondaryColor = isDark
            ? AppColors.secondaryTextDark
            : AppColors.secondaryText;

        return AlertDialog(
          backgroundColor:
              backgroundColor,
          title: Text(
            'Unfollow ${_getUserName()}?',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'You will no longer follow this user.',
            style: TextStyle(
              color: secondaryColor,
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
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: secondaryColor,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: Text(
                'Unfollow',
                style: TextStyle(
                  color: isDark
                      ? AppColors.accent
                      : AppColors.primary,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _unfollow();
    }
  }

  // ------------------------------------------------------------
  // CANCEL REQUEST CONFIRMATION
  // ------------------------------------------------------------

  Future<void> _showCancelRequestDialog() async {
    final result =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isDark =
            Theme.of(dialogContext)
                    .brightness ==
                Brightness.dark;

        final backgroundColor = isDark
            ? AppColors.inputBackgroundDark
            : AppColors.inputBackground;

        final textColor = isDark
            ? AppColors.mainTextDark
            : AppColors.mainText;

        final secondaryColor = isDark
            ? AppColors.secondaryTextDark
            : AppColors.secondaryText;

        return AlertDialog(
          backgroundColor:
              backgroundColor,
          title: Text(
            'Cancel follow request?',
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Your follow request will be removed.',
            style: TextStyle(
              color: secondaryColor,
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
              child: Text(
                'Keep Request',
                style: TextStyle(
                  color: secondaryColor,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: Text(
                'Cancel Request',
                style: TextStyle(
                  color: isDark
                      ? AppColors.accent
                      : AppColors.primary,
                  fontWeight:
                      FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result == true) {
      await _cancelFollowRequest();
    }
  }

  // ------------------------------------------------------------
  // USER NAME
  // ------------------------------------------------------------

  String _getUserName() {
    final nameFromFirestore =
        userData?['name']
            ?.toString()
            .trim();

    if (nameFromFirestore != null &&
        nameFromFirestore.isNotEmpty) {
      return nameFromFirestore;
    }

    if (widget.userName != null &&
        widget.userName!
            .trim()
            .isNotEmpty) {
      return widget.userName!.trim();
    }

    return 'User';
  }

  // ------------------------------------------------------------
  // PROFILE IMAGE
  // ------------------------------------------------------------

  String? _getProfileImage() {
    final imageFromFirestore =
        userData?['profileImage']
            ?.toString()
            .trim();

    if (imageFromFirestore != null &&
        imageFromFirestore.isNotEmpty) {
      return imageFromFirestore;
    }

    if (widget.userImage != null &&
        widget.userImage!
            .trim()
            .isNotEmpty) {
      return widget.userImage!.trim();
    }

    return null;
  }

  // ------------------------------------------------------------
  // PROFILE IMAGE WIDGET
  // ------------------------------------------------------------

  Widget _profileImage({
    required double size,
    required Color backgroundColor,
    required Color iconColor,
  }) {
    final imageUrl =
        _getProfileImage();

    if (imageUrl != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: backgroundColor,
          image: DecorationImage(
            image: NetworkImage(
              imageUrl,
            ),
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: backgroundColor,
      ),
      child: Icon(
        Icons.person_outline_rounded,
        size: size * 0.48,
        color: iconColor,
      ),
    );
  }

  // ------------------------------------------------------------
  // STAT ITEM
  // ------------------------------------------------------------

  Widget _statItem({
    required String value,
    required String label,
    required Color textColor,
    required Color secondaryColor,
    VoidCallback? onTap,
  }) {
    final child = Column(
      mainAxisAlignment:
          MainAxisAlignment.center,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: secondaryColor,
          ),
        ),
      ],
    );

    if (onTap == null) {
      return Expanded(
        child: child,
      );
    }

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius:
              BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(
              vertical: 6,
              horizontal: 4,
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // FOLLOW BUTTON
  // ------------------------------------------------------------

  Widget _followButton({
    required Color primaryColor,
    required Color cardColor,
    required Color borderColor,
    required Color textColor,
  }) {
    String buttonText;
    IconData buttonIcon;
    Color buttonBackground;
    Color buttonForeground;
    Color buttonBorder;

    if (isFollowing) {
      buttonText = 'Following';
      buttonIcon = Icons.check_rounded;
      buttonBackground = cardColor;
      buttonForeground = textColor;
      buttonBorder = borderColor;
    } else if (isRequestPending) {
      buttonText = 'Request Sent';
      buttonIcon = Icons.schedule_rounded;
      buttonBackground = cardColor;
      buttonForeground = textColor;
      buttonBorder = borderColor;
    } else {
      buttonText = 'Follow';
      buttonIcon =
          Icons.person_add_alt_1_rounded;
      buttonBackground = primaryColor;
      buttonForeground = Colors.white;
      buttonBorder = primaryColor;
    }

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: isFollowLoading
            ? null
            : _handleFollowButton,
        style: OutlinedButton.styleFrom(
          backgroundColor:
              buttonBackground,
          foregroundColor:
              buttonForeground,
          side: BorderSide(
            color: buttonBorder,
          ),
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
        child: isFollowLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child:
                    CircularProgressIndicator(
                  strokeWidth: 2,
                  color: isFollowing ||
                          isRequestPending
                      ? primaryColor
                      : Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment:
                    MainAxisAlignment.center,
                children: [
                  Icon(
                    buttonIcon,
                    size: 19,
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  Text(
                    buttonText,
                    style:
                        const TextStyle(
                      fontSize: 14,
                      fontWeight:
                          FontWeight.w700,
                    ),
                  ),
                ],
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
    final theme =
        Theme.of(context);

    final isDark =
        theme.brightness ==
            Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final primaryColor = isDark
        ? AppColors.primaryDark
        : AppColors.primary;

    final softAccentColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.softAccent;

    final textColor = isDark
        ? AppColors.mainTextDark
        : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark
        ? AppColors.borderDark
        : AppColors.border;

    final currentUser =
        _auth.currentUser;

    final isOwnProfile =
        currentUser?.uid ==
            widget.userId;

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
          'Profile',
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight:
                FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: isLoading
          ? Center(
              child:
                  CircularProgressIndicator(
                color: primaryColor,
              ),
            )
          : RefreshIndicator(
              color: primaryColor,
              backgroundColor:
                  cardColor,
              onRefresh:
                  _loadProfile,
              child:
                  SingleChildScrollView(
                physics:
                    const AlwaysScrollableScrollPhysics(),
                padding:
                    const EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  32,
                ),
                child: Column(
                  children: [
                    _profileImage(
                      size: 104,
                      backgroundColor:
                          softAccentColor,
                      iconColor:
                          primaryColor,
                    ),

                    const SizedBox(
                      height: 16,
                    ),

                    Text(
                      _getUserName(),
                      textAlign:
                          TextAlign.center,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 24,
                        fontWeight:
                            FontWeight.w700,
                      ),
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    Text(
                      'Journal writer',
                      style: TextStyle(
                        color:
                            secondaryColor,
                        fontSize: 13,
                      ),
                    ),

                    const SizedBox(
                      height: 20,
                    ),

                    if (!isOwnProfile)
                      _followButton(
                        primaryColor:
                            primaryColor,
                        cardColor:
                            cardColor,
                        borderColor:
                            borderColor,
                        textColor:
                            textColor,
                      ),

                    if (!isOwnProfile)
                      const SizedBox(
                        height: 20,
                      ),

                    // ------------------------------------------------
                    // PROFILE STATS
                    // ------------------------------------------------

                    Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .symmetric(
                        vertical: 20,
                      ),
                      decoration:
                          BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius
                                .circular(
                          18,
                        ),
                        border:
                            Border.all(
                          color:
                              borderColor,
                        ),
                      ),
                      child: Row(
                        children: [
                          // JOURNALS
                          _statItem(
                            value:
                                journalsCount
                                    .toString(),
                            label:
                                'Journals',
                            textColor:
                                textColor,
                            secondaryColor:
                                secondaryColor,
                          ),

                          Container(
                            height: 38,
                            width: 1,
                            color:
                                borderColor,
                          ),

                          // FOLLOWERS
                          _statItem(
                            value:
                                followersCount
                                    .toString(),
                            label:
                                'Followers',
                            textColor:
                                textColor,
                            secondaryColor:
                                secondaryColor,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      FollowersPage(
                                    userId:
                                        widget.userId,
                                    userName:
                                        _getUserName(),
                                  ),
                                ),
                              );
                            },
                          ),

                          Container(
                            height: 38,
                            width: 1,
                            color:
                                borderColor,
                          ),

                          // FOLLOWING
                          _statItem(
                            value:
                                followingCount
                                    .toString(),
                            label:
                                'Following',
                            textColor:
                                textColor,
                            secondaryColor:
                                secondaryColor,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      FollowingPage(
                                    userId:
                                        widget.userId,
                                    userName:
                                        _getUserName(),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(
                      height: 24,
                    ),

                    Align(
                      alignment:
                          Alignment.centerLeft,
                      child: Text(
                        'About',
                        style:
                            TextStyle(
                          color:
                              textColor,
                          fontSize: 17,
                          fontWeight:
                              FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 10,
                    ),

                    Container(
                      width:
                          double.infinity,
                      padding:
                          const EdgeInsets
                              .all(18),
                      decoration:
                          BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius
                                .circular(
                          18,
                        ),
                        border:
                            Border.all(
                          color:
                              borderColor,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,
                        children: [
                          Icon(
                            Icons
                                .auto_stories_outlined,
                            color:
                                primaryColor,
                            size: 22,
                          ),
                          const SizedBox(
                            width: 12,
                          ),
                          Expanded(
                            child: Text(
                              'A journal writer sharing thoughts, '
                              'stories and everyday moments.',
                              style:
                                  TextStyle(
                                color:
                                    secondaryColor,
                                fontSize:
                                    14,
                                height:
                                    1.5,
                              ),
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
}