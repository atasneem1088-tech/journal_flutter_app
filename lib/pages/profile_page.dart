import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // =====================================================
  // COLORS
  // =====================================================

  static const Color primary = Color(0xFF176B3A);
  static const Color primaryDark = Color(0xFF124F2B);
  static const Color lightGreen = Color(0xFFEAF4EC);
  static const Color pageBackground = Color(0xFFF8FAF8);
  static const Color textDark = Color(0xFF26332B);
  static const Color textMuted = Color(0xFF7A827C);

  User? get currentUser => FirebaseAuth.instance.currentUser;

  // =====================================================
  // PROFILE STREAM
  // =====================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream() {
    final user = currentUser;

    if (user == null) {
      return Stream.error(
        Exception('User is not logged in'),
      );
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots();
  }

  // =====================================================
  // TOTAL JOURNALS STREAM
  // ONLY CURRENT USER'S JOURNALS
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> userJournalsStream() {
    final user = currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('journals')
        .where('userId', isEqualTo: user.uid)
        .snapshots();
  }

  // =====================================================
  // GET TOTAL LIKES BY CURRENT USER
  //
  // This checks every journal's likes collection.
  // If current user's UID exists in a likes subcollection,
  // that means the current user liked that journal.
  // =====================================================

  Stream<int> getUserLikesCountStream() {
    final user = currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return FirebaseFirestore.instance
        .collection('journals')
        .snapshots()
        .asyncMap((journalsSnapshot) async {
      int likedJournals = 0;

      for (final journal in journalsSnapshot.docs) {
        final likeDoc = await FirebaseFirestore.instance
            .collection('journals')
            .doc(journal.id)
            .collection('likes')
            .doc(user.uid)
            .get();

        if (likeDoc.exists) {
          likedJournals++;
        }
      }

      return likedJournals;
    });
  }

  // =====================================================
  // SIGN OUT
  // =====================================================

  Future<void> showSignOutDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Sign Out',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: textDark,
            ),
          ),
          content: const Text(
            'Are you sure you want to sign out?',
            style: TextStyle(
              color: textMuted,
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Sign Out',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (result != true) return;

    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
      (route) => false,
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,

      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: profileStream(),

        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: primary,
              ),
            );
          }

          if (snapshot.hasError) {
            return buildErrorState();
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Profile not found',
                style: TextStyle(
                  color: textMuted,
                ),
              ),
            );
          }

          final data = snapshot.data!.data()!;

          final String name =
              data['name']?.toString() ?? '';

          final String email =
              data['email']?.toString() ?? '';

          final String rollNo =
              data['rollNo']?.toString() ?? '';

          final String? profileImage =
              data['profileImage']?.toString();

          String memberSince = '';

          if (data['createdAt'] is Timestamp) {
            final date =
                (data['createdAt'] as Timestamp).toDate();

            memberSince =
                '${_monthName(date.month)} ${date.year}';
          }

          return buildProfile(
            name: name,
            email: email,
            rollNo: rollNo,
            profileImage: profileImage,
            memberSince: memberSince,
          );
        },
      ),
    );
  }

  // =====================================================
  // PROFILE CONTENT
  // =====================================================

  Widget buildProfile({
    required String name,
    required String email,
    required String rollNo,
    required String? profileImage,
    required String memberSince,
  }) {
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),

      slivers: [
        // =================================================
        // PROFILE HERO
        // =================================================

        SliverToBoxAdapter(
          child: SizedBox(
            height: 430,

            child: Stack(
              clipBehavior: Clip.none,

              children: [
                // -----------------------------------------
                // BACKGROUND
                // -----------------------------------------

                Container(
                  height: 275,
                  width: double.infinity,

                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(38),
                    ),
                  ),

                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius:
                          const BorderRadius.vertical(
                        bottom: Radius.circular(38),
                      ),

                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,

                        colors: [
                          primaryDark.withOpacity(0.15),
                          primaryDark.withOpacity(0.72),
                        ],
                      ),
                    ),

                    child: SafeArea(
                      bottom: false,

                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          22,
                          18,
                          22,
                          0,
                        ),

                        child: const Text(
                          'My Profile',

                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // -----------------------------------------
                // PROFILE IMAGE
                // -----------------------------------------

                Positioned(
                  top: 185,
                  left: 0,
                  right: 0,

                  child: Center(
                    child: Container(
                      height: 132,
                      width: 132,

                      padding:
                          const EdgeInsets.all(5),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,

                        boxShadow: [
                          BoxShadow(
                            color:
                                Colors.black.withOpacity(0.18),
                            blurRadius: 22,
                            offset:
                                const Offset(0, 8),
                          ),
                        ],
                      ),

                      child: ClipOval(
                        child: Container(
                          color: lightGreen,

                          child: profileImage != null &&
                                  profileImage.isNotEmpty
                              ? Image.network(
                                  profileImage,
                                  fit: BoxFit.cover,

                                  errorBuilder:
                                      (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.person_rounded,
                                      size: 65,
                                      color: primary,
                                    );
                                  },
                                )
                              : const Icon(
                                  Icons.person_rounded,
                                  size: 65,
                                  color: primary,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),

                // -----------------------------------------
                // NAME
                // -----------------------------------------

                Positioned(
                  top: 330,
                  left: 25,
                  right: 25,

                  child: Center(
                    child: Text(
                      name.isEmpty
                          ? 'Your Name'
                          : name,

                      textAlign: TextAlign.center,

                      maxLines: 1,

                      overflow:
                          TextOverflow.ellipsis,

                      style: const TextStyle(
                        color: textDark,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ),

                // -----------------------------------------
                // MEMBER LABEL
                // -----------------------------------------

                Positioned(
                  top: 370,
                  left: 0,
                  right: 0,

                  child: Center(
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 6,
                      ),

                      decoration: BoxDecoration(
                        color: lightGreen,
                        borderRadius:
                            BorderRadius.circular(20),
                      ),

                      child: const Text(
                        'Journal Member',

                        style: TextStyle(
                          color: primaryDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // =================================================
        // STATS
        // =================================================

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              0,
              20,
              30,
            ),

            child: buildRealtimeStatsCard(),
          ),
        ),

        // =================================================
        // ACCOUNT TITLE
        // =================================================

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              0,
              20,
              12,
            ),

            child: const Text(
              'Account',

              style: TextStyle(
                color: textDark,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),

        // =================================================
        // ACCOUNT CARD
        // =================================================

        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 20,
            ),

            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.circular(22),

                boxShadow: [
                  BoxShadow(
                    color:
                        Colors.black.withOpacity(0.035),
                    blurRadius: 18,
                    offset:
                        const Offset(0, 6),
                  ),
                ],
              ),

              child: Column(
                children: [
                  buildAccountItem(
                    icon: Icons.email_outlined,
                    title: 'Email',
                    value: email.isEmpty
                        ? 'Not available'
                        : email,
                  ),

                  buildDivider(),

                  buildAccountItem(
                    icon: Icons.badge_outlined,
                    title: 'Roll Number',
                    value: rollNo.isEmpty
                        ? 'Not available'
                        : rollNo,
                  ),

                  buildDivider(),

                  buildAccountItem(
                    icon:
                        Icons.calendar_today_outlined,
                    title: 'Member Since',
                    value: memberSince.isEmpty
                        ? 'Not available'
                        : memberSince,
                  ),
                ],
              ),
            ),
          ),
        ),

        // =================================================
        // SIGN OUT
        // =================================================

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              20,
              30,
              20,
              40,
            ),

            child: SizedBox(
              width: double.infinity,
              height: 54,

              child: ElevatedButton.icon(
                onPressed: showSignOutDialog,

                icon: const Icon(
                  Icons.logout_rounded,
                  size: 19,
                ),

                label: const Text(
                  'Sign Out',

                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  elevation: 0,

                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(17),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // REAL-TIME STATS CARD
  // =====================================================

  Widget buildRealtimeStatsCard() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: userJournalsStream(),

      builder: (context, journalSnapshot) {
        final totalJournals =
            journalSnapshot.data?.docs.length ?? 0;

        return StreamBuilder<int>(
          stream: getUserLikesCountStream(),

          builder: (context, likesSnapshot) {
            final likes =
                likesSnapshot.data ?? 0;

            return StreamBuilder<
                DocumentSnapshot<Map<String, dynamic>>>(
              stream: profileStream(),

              builder: (context, profileSnapshot) {
                int followers = 0;

                if (profileSnapshot.hasData &&
                    profileSnapshot.data!.exists) {
                  final data =
                      profileSnapshot.data!.data();

                  followers =
                      (data?['followersCount']
                                  as num?)
                              ?.toInt() ??
                          0;
                }

                return buildStatsCard(
                  totalJournals: totalJournals,
                  followers: followers,
                  likes: likes,
                );
              },
            );
          },
        );
      },
    );
  }

  // =====================================================
  // STATS CARD
  // =====================================================

  Widget buildStatsCard({
    required int totalJournals,
    required int followers,
    required int likes,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 20,
        horizontal: 8,
      ),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius:
            BorderRadius.circular(22),

        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withOpacity(0.035),
            blurRadius: 18,
            offset:
                const Offset(0, 6),
          ),
        ],
      ),

      child: Row(
        children: [
          // =================================================
          // TOTAL JOURNALS
          // =================================================

          Expanded(
            child: buildStatItem(
              icon:
                  Icons.menu_book_outlined,
              value: totalJournals,
              label: 'Total Journals',
            ),
          ),

          buildVerticalDivider(),

          // =================================================
          // FOLLOWERS
          // =================================================

          Expanded(
            child: buildStatItem(
              icon:
                  Icons.people_outline_rounded,
              value: followers,
              label: 'Followers',
            ),
          ),

          buildVerticalDivider(),

          // =================================================
          // LIKES
          // =================================================

          Expanded(
            child: buildStatItem(
              icon:
                  Icons.favorite_border_rounded,
              value: likes,
              label: 'Likes',
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // STAT ITEM
  // =====================================================

  Widget buildStatItem({
    required IconData icon,
    required int value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: primary,
          size: 23,
        ),

        const SizedBox(height: 7),

        Text(
          '$value',

          style: const TextStyle(
            color: textDark,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 3),

        Text(
          label,

          textAlign: TextAlign.center,

          style: const TextStyle(
            color: textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // =====================================================
  // VERTICAL DIVIDER
  // =====================================================

  Widget buildVerticalDivider() {
    return Container(
      height: 55,
      width: 1,
      color: Colors.grey.shade200,
    );
  }

  // =====================================================
  // ACCOUNT ITEM
  // =====================================================

  Widget buildAccountItem({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 17,
        vertical: 16,
      ),

      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,

            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius:
                  BorderRadius.circular(13),
            ),

            child: Icon(
              icon,
              color: primary,
              size: 20,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: const TextStyle(
                    color: textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,

                  maxLines: 1,

                  overflow:
                      TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: textDark,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // DIVIDER
  // =====================================================

  Widget buildDivider() {
    return Padding(
      padding: const EdgeInsets.only(
        left: 75,
        right: 17,
      ),

      child: Divider(
        height: 1,
        thickness: 1.0,
        color: Colors.grey.shade200,
      ),
    );
  }

  // =====================================================
  // ERROR STATE
  // =====================================================

  Widget buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,

        children: [
          Container(
            height: 70,
            width: 70,

            decoration: BoxDecoration(
              color: lightGreen,
              borderRadius:
                  BorderRadius.circular(20),
            ),

            child: const Icon(
              Icons.error_outline_rounded,
              color: primary,
              size: 35,
            ),
          ),

          const SizedBox(height: 16),

          const Text(
            'Something went wrong',

            style: TextStyle(
              color: textDark,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 15),

          ElevatedButton(
            onPressed: () {
              setState(() {});
            },

            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              elevation: 0,

              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(13),
              ),
            ),

            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // MONTH
  // =====================================================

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

    if (month < 1 || month > 12) {
      return '';
    }

    return months[month - 1];
  }
}