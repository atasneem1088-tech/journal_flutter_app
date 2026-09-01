import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'firebase_options.dart';

import 'pages/signup_page.dart';
import 'pages/profile_page.dart';
import 'pages/journal_page.dart';
import 'pages/collaboration_details_page.dart';
import 'pages/add_journal_page.dart';
import 'pages/journal_detail_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

// =====================================================
// MY APP
// =====================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Journal',

      localizationsDelegates: const [
        FlutterQuillLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      supportedLocales: const [
        Locale('en'),
      ],

      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF5F8F4),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B3A),
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,

        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF5F8F4),
          elevation: 0,
          foregroundColor: Color(0xFF26352C),
        ),
      ),

      home: const SignupPage(),
    );
  }
}

// =====================================================
// MAIN PAGE
// =====================================================

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 0;

  // =====================================================
  // CHANGE TAB
  // =====================================================

  void changeTab(int index) {
    if (!mounted) return;

    setState(() {
      currentIndex = index;
    });
  }

  // =====================================================
  // OPEN ADD JOURNAL
  // =====================================================

  Future<void> openAddJournal() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AddJournalPage(),
      ),
    );

    if (!mounted) return;

    // After creating/editing journal,
    // go to Journal tab.
    setState(() {
      currentIndex = 2;
    });
  }

  // =====================================================
  // BACK
  // =====================================================

  void handleBack() {
    if (currentIndex != 0) {
      setState(() {
        currentIndex = 0;
      });
    }
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,

      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        handleBack();
      },

      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F4),

        // =================================================
        // BODY
        // =================================================

        body: IndexedStack(
          index: currentIndex,

          children: [
            HomePage(
              onAddJournal: openAddJournal,
              onProfileTap: () {
                changeTab(1);
              },
            ),

            const ProfilePage(),

            const JournalPage(),
          ],
        ),

        // =================================================
        // BOTTOM NAVIGATION
        // =================================================

        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentIndex,

          onTap: changeTab,

          type: BottomNavigationBarType.fixed,

          backgroundColor: Colors.white,

          selectedItemColor: const Color(0xFF176B3A),

          unselectedItemColor: const Color(0xFF9AA39D),

          elevation: 12,

          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),

          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
          ),

          items: const [
            BottomNavigationBarItem(
              icon: Icon(
                LucideIcons.house,
                size: 22,
              ),
              activeIcon: Icon(
                LucideIcons.house,
                size: 23,
              ),
              label: 'Home',
            ),

            BottomNavigationBarItem(
              icon: Icon(
                LucideIcons.userPen,
                size: 22,
              ),
              activeIcon: Icon(
                LucideIcons.userPen,
                size: 23,
              ),
              label: 'My Profile',
            ),

            BottomNavigationBarItem(
              icon: Icon(
                LucideIcons.notebookPen,
                size: 22,
              ),
              activeIcon: Icon(
                LucideIcons.notebookPen,
                size: 23,
              ),
              label: 'Journal',
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// HOME PAGE
// =====================================================

class HomePage extends StatelessWidget {
  final VoidCallback onAddJournal;
  final VoidCallback onProfileTap;

  const HomePage({
    super.key,
    required this.onAddJournal,
    required this.onProfileTap,
  });

  // =====================================================
  // USER NAME
  // =====================================================

  Future<String> getUserName() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return 'User';
    }

    try {
      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!document.exists) {
        return 'User';
      }

      final data = document.data();

      final name = data?['name']?.toString().trim();

      if (name == null || name.isEmpty) {
        return 'User';
      }

      return name;
    } catch (_) {
      return 'User';
    }
  }

  // =====================================================
  // JOURNALS
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getAllJournals() {
    return FirebaseFirestore.instance
        .collection('journals')
        .orderBy(
          'date',
          descending: true,
        )
        .snapshots();
  }

  // =====================================================
  // USER NAME FOR JOURNAL
  // =====================================================

  Future<String> getJournalUserName(String userId) async {
    if (userId.isEmpty) {
      return 'Unknown User';
    }

    try {
      final document = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!document.exists) {
        return 'Unknown User';
      }

      final data = document.data();

      return data?['name']?.toString() ?? 'Unknown User';
    } catch (_) {
      return 'Unknown User';
    }
  }

  // =====================================================
  // LIKES
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getLikes(
    String journalId,
  ) {
    return FirebaseFirestore.instance
        .collection('journals')
        .doc(journalId)
        .collection('likes')
        .snapshots();
  }

  Future<bool> isLiked(String journalId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return false;

    try {
      final document = await FirebaseFirestore.instance
          .collection('journals')
          .doc(journalId)
          .collection('likes')
          .doc(user.uid)
          .get();

      return document.exists;
    } catch (_) {
      return false;
    }
  }

  Future<void> toggleLike(String journalId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final reference = FirebaseFirestore.instance
          .collection('journals')
          .doc(journalId)
          .collection('likes')
          .doc(user.uid);

      final document = await reference.get();

      if (document.exists) {
        await reference.delete();
      } else {
        await reference.set({
          'userId': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Like error: $e');
    }
  }

  // =====================================================
  // COMMENTS
  // =====================================================

  Future<void> showComments(
    BuildContext context,
    String journalId,
  ) async {
    final controller = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),

      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom:
                MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),

          child: SizedBox(
            height:
                MediaQuery.of(sheetContext).size.height * 0.65,

            child: Column(
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,

                  children: [
                    const Text(
                      'Comments',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF26352C),
                      ),
                    ),

                    IconButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: StreamBuilder<
                      QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('journals')
                        .doc(journalId)
                        .collection('comments')
                        .orderBy(
                          'createdAt',
                          descending: false,
                        )
                        .snapshots(),

                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF176B3A),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Unable to load comments.',
                            style: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        );
                      }

                      final comments =
                          snapshot.data?.docs ?? [];

                      if (comments.isEmpty) {
                        return const Center(
                          child: Text(
                            'No comments yet',
                            style: TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: comments.length,

                        itemBuilder: (context, index) {
                          final comment =
                              comments[index].data();

                          final name =
                              comment['userName']?.toString() ??
                                  'User';

                          final text =
                              comment['text']?.toString() ?? '';

                          return Container(
                            margin:
                                const EdgeInsets.only(bottom: 10),

                            padding:
                                const EdgeInsets.all(12),

                            decoration: BoxDecoration(
                              color:
                                  const Color(0xFFF5F8F4),

                              borderRadius:
                                  BorderRadius.circular(15),
                            ),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,

                              children: [
                                Text(
                                  name,
                                  style:
                                      const TextStyle(
                                    fontWeight:
                                        FontWeight.bold,
                                    color:
                                        Color(0xFF176B3A),
                                  ),
                                ),

                                const SizedBox(height: 4),

                                Text(text),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,

                        decoration: InputDecoration(
                          hintText: 'Write a comment...',

                          filled: true,

                          fillColor:
                              const Color(0xFFF5F8F4),

                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(15),

                            borderSide:
                                BorderSide.none,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Container(
                      decoration: BoxDecoration(
                        color:
                            const Color(0xFF176B3A),

                        borderRadius:
                            BorderRadius.circular(14),
                      ),

                      child: IconButton(
                        onPressed: () async {
                          final text =
                              controller.text.trim();

                          if (text.isEmpty) return;

                          final user =
                              FirebaseAuth.instance.currentUser;

                          if (user == null) return;

                          String name = 'User';

                          try {
                            final userDoc =
                                await FirebaseFirestore
                                    .instance
                                    .collection('users')
                                    .doc(user.uid)
                                    .get();

                            final data =
                                userDoc.data();

                            name =
                                data?['name']?.toString() ??
                                    'User';
                          } catch (_) {}

                          try {
                            await FirebaseFirestore
                                .instance
                                .collection('journals')
                                .doc(journalId)
                                .collection('comments')
                                .add({
                              'userId': user.uid,
                              'userName': name,
                              'text': text,
                              'createdAt':
                                  FieldValue.serverTimestamp(),
                            });

                            controller.clear();
                          } catch (e) {
                            debugPrint(
                              'Comment error: $e',
                            );
                          }
                        },

                        icon: const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    controller.dispose();
  }

  // =====================================================
  // JOURNAL DETAIL
  // =====================================================

  void openJournalDetail(
    BuildContext context, {
    required String journalId,
    required String name,
    required String title,
    required String description,
    required String date,
  }) {
    if (journalId.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JournalDetailPage(
          journalId: journalId,
          name: name,
          title: title,
          description: description,
          date: date,
        ),
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<String>(
        future: getUserName(),

        builder: (context, userSnapshot) {
          final userName =
              userSnapshot.data ?? 'User';

          return Column(
            children: [
              // =================================================
              // HEADER
              // =================================================

              ClipPath(
                clipper: HomeHeaderClipper(),

                child: Container(
                  width: double.infinity,

                  padding: const EdgeInsets.fromLTRB(
                    22,
                    20,
                    22,
                    60,
                  ),

                  color:
                      const Color(0xFF176B3A),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,

                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,

                        children: [
                          Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,

                            children: [
                              const Text(
                                'My Journal',
                                style: TextStyle(
                                  color:
                                      Color(0xFFB9D9C4),
                                  fontSize: 13,
                                  fontWeight:
                                      FontWeight.w500,
                                ),
                              ),

                              const SizedBox(height: 5),

                              Text(
                                userName == 'User'
                                    ? 'Hello'
                                    : 'Hello, $userName',

                                style:
                                    const TextStyle(
                                  color:
                                      Colors.white,
                                  fontSize: 25,
                                  fontWeight:
                                      FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          // =================================================
                          // PROFILE BUTTON
                          // =================================================

                          Material(
                            color: Colors.transparent,

                            child: InkWell(
                              onTap: onProfileTap,

                              borderRadius:
                                  BorderRadius.circular(50),

                              child: Container(
                                height: 48,
                                width: 48,

                                decoration:
                                    BoxDecoration(
                                  color: Colors.white
                                      .withOpacity(0.15),

                                  shape:
                                      BoxShape.circle,
                                ),

                                child: const Icon(
                                  Icons.person_outline,
                                  color:
                                      Colors.white,
                                  size: 27,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // =================================================
                      // CREATE JOURNAL
                      // =================================================

                      Material(
                        color: Colors.transparent,

                        child: InkWell(
                          onTap: onAddJournal,

                          borderRadius:
                              BorderRadius.circular(18),

                          child: Container(
                            width: double.infinity,

                            padding:
                                const EdgeInsets.all(16),

                            decoration:
                                BoxDecoration(
                              color:
                                  Colors.white,

                              borderRadius:
                                  BorderRadius.circular(
                                18,
                              ),
                            ),

                            child: Row(
                              children: [
                                Container(
                                  height: 43,
                                  width: 43,

                                  decoration:
                                      BoxDecoration(
                                    color:
                                        const Color(
                                      0xFFE7F2E7,
                                    ),

                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      13,
                                    ),
                                  ),

                                  child:
                                      const Icon(
                                    Icons.add,
                                    color:
                                        Color(
                                      0xFF176B3A,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment
                                            .start,

                                    children: [
                                      Text(
                                        'Create New Journal',
                                        style:
                                            TextStyle(
                                          fontSize:
                                              15,
                                          fontWeight:
                                              FontWeight
                                                  .bold,
                                          color:
                                              Color(
                                            0xFF26352C,
                                          ),
                                        ),
                                      ),

                                      SizedBox(height: 3),

                                      Text(
                                        'Write about your day',
                                        style:
                                            TextStyle(
                                          fontSize:
                                              11,
                                          color:
                                              Color(
                                            0xFF7A847D,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color:
                                      Color(
                                    0xFF176B3A,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // =================================================
              // CONTENT
              // =================================================

              Expanded(
                child: StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: getAllJournals(),

                  builder: (context, snapshot) {
                    // Do NOT block navigation if Firestore
                    // is loading or has an error.

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF176B3A),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return ListView(
                        padding:
                            const EdgeInsets.fromLTRB(
                          20,
                          18,
                          20,
                          20,
                        ),

                        children: [
                          const Text(
                            'Latest Journals',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight:
                                  FontWeight.bold,
                              color:
                                  Color(0xFF26352C),
                            ),
                          ),

                          const SizedBox(height: 15),

                          _emptyState(
                            context,
                            message:
                                'No journals available right now.',
                          ),
                        ],
                      );
                    }

                    final journals =
                        snapshot.data?.docs ?? [];

                    final latestJournals =
                        journals.take(5).toList();

                    return ListView(
                      padding:
                          const EdgeInsets.fromLTRB(
                        20,
                        12,
                        20,
                        20,
                      ),

                      children: [
                        // =================================================
                        // COLLABORATORS
                        // =================================================

                        const Text(
                          'Collaborators',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                Color(0xFF26352C),
                          ),
                        ),

                        const SizedBox(height: 8),

                        _collaborationSection(
                          context,
                          journals,
                        ),

                        const SizedBox(height: 18),

                        // =================================================
                        // LATEST JOURNALS
                        // =================================================

                        const Text(
                          'Latest Journals',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                Color(0xFF26352C),
                          ),
                        ),

                        const SizedBox(height: 8),

                        if (latestJournals.isEmpty)
                          _emptyState(context)
                        else
                          ...latestJournals.map(
                            (document) {
                              final journal =
                                  document.data();

                              final journalId =
                                  document.id;

                              final title =
                                  journal['title']
                                          ?.toString() ??
                                      '';

                              final description =
                                  journal['description']
                                          ?.toString() ??
                                      '';

                              final userId =
                                  journal['userId']
                                          ?.toString() ??
                                      '';

                              String date = '';

                              final rawDate =
                                  journal['date'];

                              if (rawDate is Timestamp) {
                                final dateTime =
                                    rawDate.toDate();

                                date =
                                    '${dateTime.day}/${dateTime.month}/${dateTime.year}';
                              }

                              return FutureBuilder<String>(
                                future:
                                    getJournalUserName(
                                  userId,
                                ),

                                builder:
                                    (context,
                                        userSnapshot) {
                                  final name =
                                      userSnapshot.data ??
                                          'Loading...';

                                  return _journalCard(
                                    context: context,
                                    journalId:
                                        journalId,
                                    name: name,
                                    title: title,
                                    description:
                                        description,
                                    date: date,
                                  );
                                },
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // =====================================================
  // COLLABORATION SECTION
  // =====================================================

  Widget _collaborationSection(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> journals,
  ) {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _collaboratorCard(
        context,
        journalId: '',
        title: '',
        ownerId: '',
        ownerName: '',
        collaborators: const [],
      );
    }

    final currentUserId = user.uid;

    for (final document in journals) {
      final data = document.data();

      final ownerId =
          data['userId']?.toString() ?? '';

      final title =
          data['title']?.toString() ?? '';

      final rawCollaborators =
          data['collaborators'];

      if (rawCollaborators is! List) {
        continue;
      }

      final collaborators = rawCollaborators
          .map((item) => item.toString().trim())
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      final isOwner =
          ownerId == currentUserId;

      final isCollaborator =
          collaborators.contains(currentUserId);

      if (!isOwner && !isCollaborator) {
        continue;
      }

      if (collaborators.isEmpty) {
        continue;
      }

      return FutureBuilder<String>(
        future: getJournalUserName(ownerId),

        builder: (context, snapshot) {
          return _collaboratorCard(
            context,

            journalId: document.id,

            title: title.isEmpty
                ? 'Untitled Journal'
                : title,

            ownerId: ownerId,

            ownerName:
                snapshot.data ?? 'Unknown User',

            collaborators: collaborators,
          );
        },
      );
    }

    return _collaboratorCard(
      context,
      journalId: '',
      title: '',
      ownerId: '',
      ownerName: '',
      collaborators: const [],
    );
  }

  // =====================================================
  // COLLABORATOR CARD
  // =====================================================

  Widget _collaboratorCard(
    BuildContext context, {
    required String journalId,
    required String title,
    required String ownerId,
    required String ownerName,
    required List<String> collaborators,
  }) {
    final count = collaborators.length;

    final clickable =
        journalId.isNotEmpty && count > 0;

    return Material(
      color: Colors.transparent,

      child: InkWell(
        onTap: clickable
            ? () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        CollaborationDetailsPage(
                      journalId: journalId,
                      title: title,
                      ownerId: ownerId,
                      ownerName: ownerName,
                      collaborators: collaborators,
                    ),
                  ),
                );
              }
            : null,

        borderRadius:
            BorderRadius.circular(17),

        child: Container(
          width: double.infinity,

          margin:
              const EdgeInsets.only(bottom: 5),

          padding:
              const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 12,
          ),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius:
                BorderRadius.circular(17),

            border: Border.all(
              color:
                  const Color(0xFFE2EAE3),
            ),
          ),

          child: Row(
            children: [
              Container(
                height: 43,
                width: 43,

                decoration:
                    BoxDecoration(
                  color:
                      const Color(0xFFE5F1E6),

                  borderRadius:
                      BorderRadius.circular(12),
                ),

                child: const Icon(
                  Icons.people_outline,
                  color:
                      Color(0xFF176B3A),
                  size: 23,
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    const Text(
                      'Collaborators',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Color(0xFF26352C),
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      count == 0
                          ? 'No collaborators yet'
                          : count == 1
                              ? '1 collaborator'
                              : '$count collaborators',

                      style: const TextStyle(
                        fontSize: 10,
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
                  horizontal: 10,
                  vertical: 6,
                ),

                decoration:
                    BoxDecoration(
                  color:
                      const Color(0xFFE5F1E6),

                  borderRadius:
                      BorderRadius.circular(10),
                ),

                child: Text(
                  '$count',

                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        Color(0xFF176B3A),
                  ),
                ),
              ),

              const SizedBox(width: 7),

              Icon(
                Icons.chevron_right,
                color: clickable
                    ? const Color(0xFF176B3A)
                    : Colors.grey,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // JOURNAL CARD
  // =====================================================

  Widget _journalCard({
    required BuildContext context,
    required String journalId,
    required String name,
    required String title,
    required String description,
    required String date,
  }) {
    String firstLine =
        description.replaceAll('\n', ' ').trim();

    if (firstLine.isEmpty) {
      firstLine = 'No description';
    }

    return Material(
      color: Colors.transparent,

      child: InkWell(
        onTap: journalId.isEmpty
            ? null
            : () {
                openJournalDetail(
                  context,
                  journalId: journalId,
                  name: name,
                  title: title,
                  description: description,
                  date: date,
                );
              },

        borderRadius:
            BorderRadius.circular(20),

        child: Container(
          margin:
              const EdgeInsets.only(bottom: 15),

          padding:
              const EdgeInsets.all(17),

          decoration: BoxDecoration(
            color: Colors.white,

            borderRadius:
                BorderRadius.circular(20),

            border: Border.all(
              color:
                  const Color(0xFFE4EBE5),
            ),

            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withOpacity(0.035),
                blurRadius: 10,
                offset:
                    const Offset(0, 4),
              ),
            ],
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  Container(
                    height: 38,
                    width: 38,

                    decoration:
                        BoxDecoration(
                      color:
                          const Color(0xFFE7F2E7),

                      borderRadius:
                          BorderRadius.circular(12),
                    ),

                    child: const Icon(
                      Icons.person_outline,
                      color:
                          Color(0xFF176B3A),
                      size: 21,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      name,

                      style:
                          const TextStyle(
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Color(0xFF26352C),
                      ),
                    ),
                  ),

                  Text(
                    date,

                    style:
                        const TextStyle(
                      fontSize: 10,
                      color:
                          Color(0xFF7A847D),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Text(
                title,

                maxLines: 1,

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

              const SizedBox(height: 7),

              Text(
                firstLine,

                maxLines: 1,

                overflow:
                    TextOverflow.ellipsis,

                style:
                    const TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color:
                      Color(0xFF6F7972),
                ),
              ),

              const SizedBox(height: 15),

              const Divider(
                height: 1,
                color:
                    Color(0xFFE8ECE8),
              ),

              const SizedBox(height: 7),

              Row(
                children: [
                  // =================================================
                  // LIKE
                  // =================================================

                  StreamBuilder<
                      QuerySnapshot<
                          Map<String, dynamic>>>(
                    stream:
                        getLikes(journalId),

                    builder:
                        (context, snapshot) {
                      final count =
                          snapshot.data?.docs.length ??
                              0;

                      return FutureBuilder<bool>(
                        future:
                            isLiked(journalId),

                        builder:
                            (context,
                                likedSnapshot) {
                          final liked =
                              likedSnapshot.data ??
                                  false;

                          return Material(
                            color:
                                Colors.transparent,

                            child: InkWell(
                              onTap: () {
                                toggleLike(
                                  journalId,
                                );
                              },

                              borderRadius:
                                  BorderRadius
                                      .circular(
                                10,
                              ),

                              child: Padding(
                                padding:
                                    const EdgeInsets
                                        .all(7),

                                child: Row(
                                  children: [
                                    Icon(
                                      liked
                                          ? Icons.favorite
                                          : Icons
                                              .favorite_border,

                                      size: 20,

                                      color: liked
                                          ? Colors.redAccent
                                          : const Color(
                                              0xFF7A857D,
                                            ),
                                    ),

                                    const SizedBox(
                                        width: 5),

                                    Text(
                                      '$count Likes',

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
                            ),
                          );
                        },
                      );
                    },
                  ),

                  const SizedBox(width: 10),

                  // =================================================
                  // COMMENTS
                  // =================================================

                  StreamBuilder<
                      QuerySnapshot<
                          Map<String, dynamic>>>(
                    stream:
                        FirebaseFirestore.instance
                            .collection('journals')
                            .doc(journalId)
                            .collection('comments')
                            .snapshots(),

                    builder:
                        (context, snapshot) {
                      final count =
                          snapshot.data?.docs.length ??
                              0;

                      return Material(
                        color:
                            Colors.transparent,

                        child: InkWell(
                          onTap: () {
                            showComments(
                              context,
                              journalId,
                            );
                          },

                          borderRadius:
                              BorderRadius.circular(
                            10,
                          ),

                          child: Padding(
                            padding:
                                const EdgeInsets.all(
                              7,
                            ),

                            child: Row(
                              children: [
                                const Icon(
                                  Icons
                                      .chat_bubble_outline,
                                  size: 19,
                                  color:
                                      Color(
                                    0xFF7A857D,
                                  ),
                                ),

                                const SizedBox(
                                    width: 5),

                                Text(
                                  '$count Comments',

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
                        ),
                      );
                    },
                  ),

                  const Spacer(),

                  const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color:
                        Color(0xFF176B3A),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // EMPTY STATE
  // =====================================================

  Widget _emptyState(
    BuildContext context, {
    String message =
        'Create your first journal entry.',
  }) {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(30),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [
            Container(
              height: 80,
              width: 80,

              decoration:
                  const BoxDecoration(
                color:
                    Color(0xFFE7F2E7),
                shape:
                    BoxShape.circle,
              ),

              child: const Icon(
                Icons.menu_book_outlined,
                size: 38,
                color:
                    Color(0xFF176B3A),
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              'No journals yet',

              style:
                  TextStyle(
                fontSize: 18,
                fontWeight:
                    FontWeight.bold,
                color:
                    Color(0xFF26352C),
              ),
            ),

            const SizedBox(height: 8),

            Text(
              message,

              textAlign:
                  TextAlign.center,

              style:
                  const TextStyle(
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed:
                  onAddJournal,

              icon:
                  const Icon(Icons.add),

              label:
                  const Text(
                'Create Journal',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF176B3A),

                foregroundColor:
                    Colors.white,

                elevation: 0,

                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================
// HEADER CLIPPER
// =====================================================

class HomeHeaderClipper
    extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();

    path.moveTo(0, 0);

    path.lineTo(
      0,
      size.height - 30,
    );

    path.quadraticBezierTo(
      size.width * 0.50,
      size.height + 25,
      size.width,
      size.height - 30,
    );

    path.lineTo(
      size.width,
      0,
    );

    path.close();

    return path;
  }

  @override
  bool shouldReclip(
    CustomClipper<Path> oldClipper,
  ) {
    return false;
  }
}