import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shimmer/shimmer.dart';

import 'firebase_options.dart';

import 'pages/signup_page.dart';
import 'pages/profile_page.dart';
import 'pages/journal_page.dart';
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

      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF5F8F4),

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF176B3A),
        ),

        fontFamily: 'Roboto',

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

  String userName = '';

  bool isLoadingUser = true;

  @override
  void initState() {
    super.initState();

    getUserName();
  }

  // =====================================================
  // GET CURRENT USER NAME
  // =====================================================

  Future<void> getUserName() async {
    final User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      if (!mounted) return;

      setState(() {
        userName = '';
        isLoadingUser = false;
      });

      return;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>>
          userDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .get();

      if (!mounted) return;

      final data = userDocument.data();

      setState(() {
        userName = data?['name']?.toString() ?? '';
        isLoadingUser = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        userName = '';
        isLoadingUser = false;
      });
    }
  }

  // =====================================================
  // ADD JOURNAL FROM HOME
  // =====================================================

  Future<void> addJournalFromHome() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddJournalPage(),
      ),
    );

    if (!mounted) return;

    setState(() {
      currentIndex = 2;
    });
  }

  // =====================================================
  // BACK BUTTON
  // =====================================================

  void handleBack() {
    if (currentIndex != 0) {
      setState(() {
        currentIndex = 0;
      });
    }
  }

  // =====================================================
  // BUILD MAIN PAGE
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,

      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          handleBack();
        }
      },

      child: Scaffold(
        body: IndexedStack(
          index: currentIndex,

          children: [
            // =================================================
            // HOME
            // =================================================

            isLoadingUser
                ? const HomeShimmer()
                : HomePage(
                    userName: userName,
                    onAddJournal: addJournalFromHome,
                  ),

            // =================================================
            // PROFILE
            // =================================================

            const ProfilePage(),

            // =================================================
            // JOURNAL
            // =================================================

            const JournalPage(),
          ],
        ),

        // =================================================
        // BOTTOM NAVIGATION
        // =================================================

        bottomNavigationBar: BottomNavigationBar(
          currentIndex: currentIndex,

          onTap: (index) {
            setState(() {
              currentIndex = index;
            });
          },

          type: BottomNavigationBarType.fixed,

          backgroundColor: Colors.white,

          selectedItemColor:
              const Color(0xFF176B3A),

          unselectedItemColor:
              const Color(0xFF9AA39D),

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
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),

            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'My Profile',
            ),

            BottomNavigationBarItem(
              icon: Icon(Icons.menu_book_outlined),
              activeIcon: Icon(Icons.menu_book),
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
  final String userName;

  final VoidCallback onAddJournal;

  const HomePage({
    super.key,
    required this.userName,
    required this.onAddJournal,
  });

  // =====================================================
  // GET ALL JOURNALS
  // =====================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getAllJournals() {
    return FirebaseFirestore.instance
        .collection('journals')
        .orderBy(
          'date',
          descending: true,
        )
        .snapshots();
  }

  // =====================================================
  // GET JOURNAL USER NAME
  // =====================================================

  Future<String> getJournalUserName(
    String userId,
  ) async {
    try {
      if (userId.isEmpty) {
        return 'Unknown User';
      }

      final document =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(userId)
              .get();

      if (!document.exists) {
        return 'Unknown User';
      }

      final data = document.data();

      return data?['name']?.toString() ??
          'Unknown User';
    } catch (e) {
      return 'Unknown User';
    }
  }

  // =====================================================
  // GET LIKES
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

  // =====================================================
  // CHECK LIKE
  // =====================================================

  Future<bool> isLiked(
    String journalId,
  ) async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return false;
    }

    final document =
        await FirebaseFirestore.instance
            .collection('journals')
            .doc(journalId)
            .collection('likes')
            .doc(user.uid)
            .get();

    return document.exists;
  }

  // =====================================================
  // LIKE / UNLIKE
  // =====================================================

  Future<void> toggleLike(
    String journalId,
  ) async {
    final user =
        FirebaseAuth.instance.currentUser;

    if (user == null) {
      return;
    }

    final reference =
        FirebaseFirestore.instance
            .collection('journals')
            .doc(journalId)
            .collection('likes')
            .doc(user.uid);

    final document =
        await reference.get();

    if (document.exists) {
      await reference.delete();
    } else {
      await reference.set({
        'userId': user.uid,
        'createdAt':
            FieldValue.serverTimestamp(),
      });
    }
  }

  // =====================================================
  // COMMENTS
  // =====================================================

  Future<void> showComments(
    BuildContext context,
    String journalId,
  ) async {
    final controller =
        TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,

      shape:
          const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),

      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom:
                MediaQuery.of(context)
                        .viewInsets
                        .bottom +
                    20,
          ),

          child: SizedBox(
            height:
                MediaQuery.of(context)
                        .size
                        .height *
                    0.65,

            child: Column(
              children: [
                // HEADER

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,

                  children: [
                    const Text(
                      'Comments',

                      style:
                          TextStyle(
                        fontSize: 20,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Color(
                          0xFF26352C,
                        ),
                      ),
                    ),

                    IconButton(
                      onPressed: () {
                        Navigator.pop(
                            context);
                      },

                      icon:
                          const Icon(
                        Icons.close,
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                    height: 10),

                // COMMENTS LIST

                Expanded(
                  child:
                      StreamBuilder<
                          QuerySnapshot<
                              Map<String,
                                  dynamic>>>(
                    stream:
                        FirebaseFirestore
                            .instance
                            .collection(
                                'journals')
                            .doc(
                              journalId,
                            )
                            .collection(
                                'comments')
                            .orderBy(
                              'createdAt',
                              descending:
                                  false,
                            )
                            .snapshots(),

                    builder:
                        (context,
                            snapshot) {
                      if (snapshot
                              .connectionState ==
                          ConnectionState
                              .waiting) {
                        return const Center(
                          child:
                              CircularProgressIndicator(
                            color:
                                Color(
                              0xFF176B3A,
                            ),
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Error: ${snapshot.error}',
                          ),
                        );
                      }

                      if (!snapshot.hasData ||
                          snapshot.data!
                              .docs
                              .isEmpty) {
                        return const Center(
                          child: Text(
                            'No comments yet',
                            style:
                                TextStyle(
                              color:
                                  Colors.grey,
                            ),
                          ),
                        );
                      }

                      final comments =
                          snapshot.data!
                              .docs;

                      return ListView.builder(
                        itemCount:
                            comments.length,

                        itemBuilder:
                            (context,
                                index) {
                          final comment =
                              comments[index]
                                  .data();

                          final name =
                              comment[
                                      'userName'] ??
                                  'User';

                          final text =
                              comment[
                                      'text'] ??
                                  '';

                          return Container(
                            margin:
                                const EdgeInsets
                                    .only(
                              bottom: 10,
                            ),

                            padding:
                                const EdgeInsets
                                    .all(
                              12,
                            ),

                            decoration:
                                BoxDecoration(
                              color:
                                  const Color(
                                0xFFF5F8F4,
                              ),

                              borderRadius:
                                  BorderRadius
                                      .circular(
                                15,
                              ),
                            ),

                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment
                                      .start,

                              children: [
                                Text(
                                  name,

                                  style:
                                      const TextStyle(
                                    fontWeight:
                                        FontWeight
                                            .bold,

                                    color:
                                        Color(
                                      0xFF176B3A,
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                    height: 4),

                                Text(text),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(
                    height: 10),

                // COMMENT INPUT

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller:
                            controller,

                        decoration:
                            InputDecoration(
                          hintText:
                              'Write a comment...',

                          filled: true,

                          fillColor:
                              const Color(
                            0xFFF5F8F4,
                          ),

                          border:
                              OutlineInputBorder(
                            borderRadius:
                                BorderRadius
                                    .circular(
                              15,
                            ),

                            borderSide:
                                BorderSide.none,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                        width: 8),

                    Container(
                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                          0xFF176B3A,
                        ),

                        borderRadius:
                            BorderRadius
                                .circular(
                          14,
                        ),
                      ),

                      child: IconButton(
                        onPressed:
                            () async {
                          final text =
                              controller
                                  .text
                                  .trim();

                          if (text.isEmpty) {
                            return;
                          }

                          final user =
                              FirebaseAuth
                                  .instance
                                  .currentUser;

                          if (user == null) {
                            return;
                          }

                          String name =
                              'User';

                          try {
                            final userDoc =
                                await FirebaseFirestore
                                    .instance
                                    .collection(
                                        'users')
                                    .doc(
                                      user.uid,
                                    )
                                    .get();

                            name =
                                userDoc
                                        .data()?[
                                    'name'] ??
                                    'User';
                          } catch (_) {}

                          await FirebaseFirestore
                              .instance
                              .collection(
                                  'journals')
                              .doc(
                                journalId,
                              )
                              .collection(
                                  'comments')
                              .add({
                            'userId':
                                user.uid,

                            'userName':
                                name,

                            'text':
                                text,

                            'createdAt':
                                FieldValue
                                    .serverTimestamp(),
                          });

                          controller.clear();
                        },

                        icon:
                            const Icon(
                          Icons.send,
                          color:
                              Colors.white,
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
  // OPEN JOURNAL DETAIL
  // =====================================================

  void openJournalDetail(
    BuildContext context, {
    required String journalId,
    required String name,
    required String title,
    required String description,
    required String date,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            JournalDetailPage(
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
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F8F4),

      body: SafeArea(
        child: Column(
          children: [
            // =================================================
            // GREEN HEADER
            // =================================================

            ClipPath(
              clipper:
                  HomeHeaderClipper(),

              child: Container(
                width:
                    double.infinity,

                padding:
                    const EdgeInsets
                        .fromLTRB(
                  22,
                  20,
                  22,
                  60,
                ),

                color:
                    const Color(
                  0xFF176B3A,
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,

                  children: [
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .spaceBetween,

                      children: [
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,

                          children: [
                            const Text(
                              'My Journal',

                              style:
                                  TextStyle(
                                color:
                                    Color(
                                  0xFFB9D9C4,
                                ),
                                fontSize:
                                    13,
                                fontWeight:
                                    FontWeight
                                        .w500,
                              ),
                            ),

                            const SizedBox(
                                height: 5),

                            Text(
                              'Hello, $userName',

                              style:
                                  const TextStyle(
                                color:
                                    Colors.white,
                                fontSize:
                                    25,
                                fontWeight:
                                    FontWeight
                                        .bold,
                              ),
                            ),
                          ],
                        ),

                        Container(
                          height: 48,
                          width: 48,

                          decoration:
                              BoxDecoration(
                            color: Colors
                                .white
                                .withOpacity(
                              0.15,
                            ),

                            shape:
                                BoxShape
                                    .circle,
                          ),

                          child:
                              const Icon(
                            Icons
                                .person_outline,
                            color:
                                Colors.white,
                            size: 27,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                        height: 22),

                    // CREATE NEW JOURNAL

                    GestureDetector(
                      onTap:
                          onAddJournal,

                      child:
                          Container(
                        width:
                            double.infinity,

                        padding:
                            const EdgeInsets
                                .all(
                          16,
                        ),

                        decoration:
                            BoxDecoration(
                          color:
                              Colors.white,

                          borderRadius:
                              BorderRadius
                                  .circular(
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

                            const SizedBox(
                                width: 12),

                            const Expanded(
                              child:
                                  Column(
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

                                  SizedBox(
                                      height: 3),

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
                              Icons
                                  .arrow_forward_ios,

                              size: 16,

                              color:
                                  Color(
                                0xFF176B3A,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // =================================================
            // JOURNALS TITLE
            // =================================================

            const Padding(
              padding:
                  EdgeInsets.fromLTRB(
                20,
                12,
                20,
                8,
              ),

              child: Align(
                alignment:
                    Alignment.centerLeft,

                child: Text(
                  'Latest Journals',

                  style:
                      TextStyle(
                    fontSize: 20,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        Color(
                      0xFF26352C,
                    ),
                  ),
                ),
              ),
            ),

            // =================================================
            // JOURNAL LIST
            // =================================================

            Expanded(
              child:
                  StreamBuilder<
                      QuerySnapshot<
                          Map<String,
                              dynamic>>>(
                stream:
                    getAllJournals(),

                builder:
                    (context,
                        snapshot) {
                  // =================================================
                  // LOADING
                  // =================================================

                  if (snapshot
                          .connectionState ==
                      ConnectionState
                          .waiting) {
                    return const JournalShimmerList();
                  }

                  // =================================================
                  // ERROR
                  // =================================================

                  if (snapshot.hasError) {
                    return Center(
                      child:
                          Padding(
                        padding:
                            const EdgeInsets
                                .all(
                          20,
                        ),

                        child: Text(
                          'Error: ${snapshot.error}',
                          textAlign:
                              TextAlign
                                  .center,
                        ),
                      ),
                    );
                  }

                  // =================================================
                  // EMPTY
                  // =================================================

                  if (!snapshot.hasData ||
                      snapshot.data!
                          .docs
                          .isEmpty) {
                    return _emptyState();
                  }

                  // =================================================
                  // ALL JOURNALS
                  // =================================================

                  final journals =
                      snapshot.data!
                          .docs;

                  return ListView.builder(
                    padding:
                        const EdgeInsets
                            .fromLTRB(
                      20,
                      5,
                      20,
                      90,
                    ),

                    itemCount:
                        journals.length,

                    itemBuilder:
                        (context,
                            index) {
                      final document =
                          journals[index];

                      final journal =
                          document.data();

                      final journalId =
                          document.id;

                      final title =
                          journal['title']
                                  ?.toString() ??
                              '';

                      final description =
                          journal[
                                      'description']
                                  ?.toString() ??
                              '';

                      final userId =
                          journal['userId']
                                  ?.toString() ??
                              '';

                      String date = '';

                      if (journal['date']
                          is Timestamp) {
                        final dateTime =
                            (journal['date']
                                    as Timestamp)
                                .toDate();

                        date =
                            '${dateTime.day}/${dateTime.month}/${dateTime.year}';
                      }

                      return FutureBuilder<
                          String>(
                        future:
                            getJournalUserName(
                          userId,
                        ),

                        builder:
                            (context,
                                userSnapshot) {
                          final name =
                              userSnapshot
                                      .data ??
                                  'Loading...';

                          return _journalCard(
                            context:
                                context,

                            journalId:
                                journalId,

                            name:
                                name,

                            title:
                                title,

                            description:
                                description,

                            date:
                                date,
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
    // ===================================================
    // FIRST LINE ONLY
    // ===================================================

    String firstLine = description
        .replaceAll('\n', ' ')
        .trim();

    if (firstLine.isEmpty) {
      firstLine = 'No description';
    }

    return GestureDetector(
      onTap: () {
        openJournalDetail(
          context,

          journalId:
              journalId,

          name:
              name,

          title:
              title,

          description:
              description,

          date:
              date,
        );
      },

      child: Container(
        margin:
            const EdgeInsets.only(
          bottom: 15,
        ),

        padding:
            const EdgeInsets.all(
          17,
        ),

        decoration:
            BoxDecoration(
          color:
              Colors.white,

          borderRadius:
              BorderRadius.circular(
            20,
          ),

          border:
              Border.all(
            color:
                const Color(
              0xFFE4EBE5,
            ),
          ),

          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withOpacity(
                0.035,
              ),

              blurRadius: 10,

              offset:
                  const Offset(
                0,
                4,
              ),
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment
                  .start,

          children: [
            // =================================================
            // USER + DATE
            // =================================================

            Row(
              children: [
                Container(
                  height: 38,
                  width: 38,

                  decoration:
                      BoxDecoration(
                    color:
                        const Color(
                      0xFFE7F2E7,
                    ),

                    borderRadius:
                        BorderRadius
                            .circular(
                      12,
                    ),
                  ),

                  child:
                      const Icon(
                    Icons
                        .person_outline,

                    color:
                        Color(
                      0xFF176B3A,
                    ),

                    size: 21,
                  ),
                ),

                const SizedBox(
                    width: 10),

                Expanded(
                  child: Text(
                    name,

                    style:
                        const TextStyle(
                      fontWeight:
                          FontWeight.bold,

                      color:
                          Color(
                        0xFF26352C,
                      ),
                    ),
                  ),
                ),

                Text(
                  date,

                  style:
                      const TextStyle(
                    fontSize: 10,

                    color:
                        Color(
                      0xFF7A847D,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(
                height: 14),

            // =================================================
            // TITLE
            // =================================================

            Text(
              title,

              maxLines: 1,

              overflow:
                  TextOverflow
                      .ellipsis,

              style:
                  const TextStyle(
                fontSize: 18,

                fontWeight:
                    FontWeight.bold,

                color:
                    Color(
                  0xFF26352C,
                ),
              ),
            ),

            const SizedBox(
                height: 7),

            // =================================================
            // DESCRIPTION - ONLY ONE LINE
            // =================================================

            Text(
              firstLine,

              maxLines: 1,

              overflow:
                  TextOverflow
                      .ellipsis,

              style:
                  const TextStyle(
                fontSize: 13,

                height: 1.5,

                color:
                    Color(
                  0xFF6F7972,
                ),
              ),
            ),

            const SizedBox(
                height: 15),

            const Divider(
              height: 1,

              color:
                  Color(
                0xFFE8ECE8,
              ),
            ),

            const SizedBox(
                height: 7),

            // =================================================
            // LIKE + COMMENT + ARROW
            // =================================================

            Row(
              children: [
                // LIKE
                StreamBuilder<
                    QuerySnapshot<
                        Map<String,
                            dynamic>>>(
                  stream:
                      getLikes(
                    journalId,
                  ),

                  builder:
                      (context,
                          snapshot) {
                    final count =
                        snapshot
                                .data
                                ?.docs
                                .length ??
                            0;

                    return FutureBuilder<
                        bool>(
                      future:
                          isLiked(
                        journalId,
                      ),

                      builder:
                          (context,
                              likedSnapshot) {
                        final liked =
                            likedSnapshot
                                    .data ??
                                false;

                        return InkWell(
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

                          child:
                              Padding(
                            padding:
                                const EdgeInsets
                                    .all(
                              7,
                            ),

                            child:
                                Row(
                              children: [
                                Icon(
                                  liked
                                      ? Icons
                                          .favorite
                                      : Icons
                                          .favorite_border,

                                  size:
                                      20,

                                  color:
                                      liked
                                          ? Colors
                                              .redAccent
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
                                    fontSize:
                                        11,

                                    color:
                                        Color(
                                      0xFF7A857D,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                const SizedBox(
                    width: 10),

                // COMMENTS
                StreamBuilder<
                    QuerySnapshot<
                        Map<String,
                            dynamic>>>(
                  stream:
                      FirebaseFirestore
                          .instance
                          .collection(
                              'journals')
                          .doc(
                            journalId,
                          )
                          .collection(
                              'comments')
                          .snapshots(),

                  builder:
                      (context,
                          snapshot) {
                    final count =
                        snapshot
                                .data
                                ?.docs
                                .length ??
                            0;

                    return InkWell(
                      onTap: () {
                        showComments(
                          context,
                          journalId,
                        );
                      },

                      borderRadius:
                          BorderRadius
                              .circular(
                        10,
                      ),

                      child:
                          Padding(
                        padding:
                            const EdgeInsets
                                .all(
                          7,
                        ),

                        child:
                            Row(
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
                                fontSize:
                                    11,

                                color:
                                    Color(
                                  0xFF7A857D,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const Spacer(),

                // =================================================
                // OPEN DETAIL ARROW
                // =================================================

                const Icon(
                  Icons
                      .arrow_forward_ios,

                  size: 15,

                  color:
                      Color(
                    0xFF176B3A,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // EMPTY STATE
  // =====================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding:
            const EdgeInsets.all(
          30,
        ),

        child: Column(
          mainAxisAlignment:
              MainAxisAlignment
                  .center,

          children: [
            Container(
              height: 80,
              width: 80,

              decoration:
                  const BoxDecoration(
                color:
                    Color(
                  0xFFE7F2E7,
                ),

                shape:
                    BoxShape.circle,
              ),

              child:
                  const Icon(
                Icons
                    .menu_book_outlined,

                size: 38,

                color:
                    Color(
                  0xFF176B3A,
                ),
              ),
            ),

            const SizedBox(
                height: 15),

            const Text(
              'No journals yet',

              style:
                  TextStyle(
                fontSize: 18,

                fontWeight:
                    FontWeight.bold,

                color:
                    Color(
                  0xFF26352C,
                ),
              ),
            ),

            const SizedBox(
                height: 8),

            const Text(
              'Create your first journal entry.',

              textAlign:
                  TextAlign.center,

              style:
                  TextStyle(
                color:
                    Colors.grey,
              ),
            ),

            const SizedBox(
                height: 20),

            ElevatedButton.icon(
              onPressed:
                  onAddJournal,

              icon:
                  const Icon(
                Icons.add,
              ),

              label:
                  const Text(
                'Create Journal',
              ),

              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    const Color(
                  0xFF176B3A,
                ),

                foregroundColor:
                    Colors.white,

                elevation: 0,

                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius
                          .circular(
                    13,
                  ),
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
// HOME HEADER PARABOLA
// =====================================================

class HomeHeaderClipper
    extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path =
        Path();

    path.moveTo(
      0,
      0,
    );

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
    CustomClipper<Path>
        oldClipper,
  ) {
    return false;
  }
}

// =====================================================
// HOME SHIMMER
// =====================================================

class HomeShimmer
    extends StatelessWidget {
  const HomeShimmer({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color(0xFFF5F8F4),

      body: SafeArea(
        child: Shimmer.fromColors(
          baseColor:
              const Color(0xFFE2E8E3),

          highlightColor:
              const Color(0xFFF7FAF7),

          child: Column(
            children: [
              // GREEN HEADER SKELETON

              Container(
                height: 245,
                width:
                    double.infinity,

                decoration:
                    const BoxDecoration(
                  color:
                      Color(0xFFE2E8E3),

                  borderRadius:
                      BorderRadius.only(
                    bottomLeft:
                        Radius.circular(
                      45,
                    ),

                    bottomRight:
                        Radius.circular(
                      45,
                    ),
                  ),
                ),

                padding:
                    const EdgeInsets
                        .all(
                  22,
                ),

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment
                          .start,

                  children: [
                    const SizedBox(
                        height: 10),

                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .spaceBetween,

                      children: [
                        Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,

                          children: [
                            skeletonBox(
                              width: 80,
                              height: 12,
                            ),

                            const SizedBox(
                                height: 10),

                            skeletonBox(
                              width: 150,
                              height: 25,
                            ),
                          ],
                        ),

                        skeletonCircle(
                          size: 48,
                        ),
                      ],
                    ),

                    const SizedBox(
                        height: 25),

                    skeletonBox(
                      width:
                          double.infinity,

                      height: 70,

                      radius: 18,
                    ),
                  ],
                ),
              ),

              // TITLE SKELETON

              Padding(
                padding:
                    const EdgeInsets
                        .fromLTRB(
                  20,
                  18,
                  20,
                  12,
                ),

                child: Align(
                  alignment:
                      Alignment.centerLeft,

                  child: skeletonBox(
                    width: 140,
                    height: 20,
                  ),
                ),
              ),

              // JOURNAL SKELETON

              const Expanded(
                child:
                    JournalShimmerList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// JOURNAL SHIMMER LIST
// =====================================================

class JournalShimmerList
    extends StatelessWidget {
  const JournalShimmerList({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor:
          const Color(0xFFE2E8E3),

      highlightColor:
          const Color(0xFFF7FAF7),

      child: ListView.builder(
        padding:
            const EdgeInsets
                .fromLTRB(
          20,
          5,
          20,
          90,
        ),

        itemCount: 4,

        itemBuilder:
            (context, index) {
          return Container(
            margin:
                const EdgeInsets
                    .only(
              bottom: 15,
            ),

            padding:
                const EdgeInsets
                    .all(
              17,
            ),

            decoration:
                BoxDecoration(
              color:
                  Colors.white,

              borderRadius:
                  BorderRadius
                      .circular(
                20,
              ),
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment
                      .start,

              children: [
                Row(
                  children: [
                    skeletonCircle(
                      size: 38,
                    ),

                    const SizedBox(
                        width: 10),

                    skeletonBox(
                      width: 100,
                      height: 14,
                    ),

                    const Spacer(),

                    skeletonBox(
                      width: 55,
                      height: 10,
                    ),
                  ],
                ),

                const SizedBox(
                    height: 16),

                skeletonBox(
                  width: 190,
                  height: 20,
                ),

                const SizedBox(
                    height: 10),

                // ONE LINE DESCRIPTION
                skeletonBox(
                  width:
                      double.infinity,
                  height: 12,
                ),

                const SizedBox(
                    height: 18),

                const Divider(
                  color:
                      Color(0xFFE2E8E3),
                ),

                const SizedBox(
                    height: 10),

                Row(
                  children: [
                    skeletonBox(
                      width: 75,
                      height: 13,
                    ),

                    const SizedBox(
                        width: 20),

                    skeletonBox(
                      width: 90,
                      height: 13,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// =====================================================
// SKELETON BOX
// =====================================================

Widget skeletonBox({
  required double width,
  required double height,
  double radius = 8,
}) {
  return Container(
    width: width,
    height: height,

    decoration:
        BoxDecoration(
      color:
          const Color(0xFFE2E8E3),

      borderRadius:
          BorderRadius.circular(
        radius,
      ),
    ),
  );
}

// =====================================================
// SKELETON CIRCLE
// =====================================================

Widget skeletonCircle({
  required double size,
}) {
  return Container(
    width: size,
    height: size,

    decoration:
        const BoxDecoration(
      color:
          Color(0xFFE2E8E3),

      shape:
          BoxShape.circle,
    ),
  );
}