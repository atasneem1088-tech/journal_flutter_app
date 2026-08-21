import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';

import 'pages/signup_page.dart';
import 'pages/profile_page.dart';
import 'pages/journal_page.dart';
import 'pages/add_journal_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

// ==========================================
// MY APP
// ==========================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'My Journal',

      theme: ThemeData(
        scaffoldBackgroundColor:
            const Color(0xFFF2F6EF),

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8BCF73),
        ),
      ),

      home: const SignupPage(),
    );
  }
}

// ==========================================
// MAIN PAGE
// ==========================================

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 0;

  String? userName;

  bool isLoadingUser = true;

  @override
  void initState() {
    super.initState();

    getUserName();
  }

  // ==========================================
  // GET CURRENT USER NAME
  // ==========================================

  Future<void> getUserName() async {
    User? currentUser =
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
      DocumentSnapshot<Map<String, dynamic>>
          userDocument =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(currentUser.uid)
              .get();

      if (!mounted) return;

      if (userDocument.exists) {
        final data = userDocument.data();

        setState(() {
          userName = data?['name'] ?? '';
          isLoadingUser = false;
        });
      } else {
        setState(() {
          userName = '';
          isLoadingUser = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        userName = '';
        isLoadingUser = false;
      });
    }
  }

  // ==========================================
  // ADD JOURNAL
  // ==========================================

  Future<void> addJournalFromHome() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const AddJournalPage(),
      ),
    );

    if (!mounted) return;

    setState(() {
      currentIndex = 2;
    });
  }

  // ==========================================
  // BACK BUTTON
  // ==========================================

  void handleBack() {
    if (currentIndex != 0) {
      // Profile / Journal → Home
      setState(() {
        currentIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // ========================================
    // USER NAME LOADING
    // ========================================

    if (isLoadingUser) {
      return const Scaffold(
        backgroundColor:
            Color(0xFFF2F6EF),

        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF70AF61),
          ),
        ),
      );
    }

    // ========================================
    // MAIN PAGE
    // ========================================

    return PopScope(
      canPop: false,

      onPopInvokedWithResult:
          (didPop, result) {
        handleBack();
      },

      child: Scaffold(
        body: IndexedStack(
          index: currentIndex,

          children: [
            // HOME
            HomePage(
              userName: userName ?? '',
              onAddJournal:
                  addJournalFromHome,
            ),

            // PROFILE
            const ProfilePage(),

            // JOURNAL
            const JournalPage(),
          ],
        ),

        // =====================================
        // BOTTOM NAVIGATION
        // =====================================

        bottomNavigationBar:
            BottomNavigationBar(
          currentIndex: currentIndex,

          onTap: (index) {
            setState(() {
              currentIndex = index;
            });
          },

          type:
              BottomNavigationBarType.fixed,

          backgroundColor: Colors.white,

          selectedItemColor:
              const Color(0xFF79BD68),

          unselectedItemColor:
              Colors.grey,

          elevation: 10,

          items: const [
            BottomNavigationBarItem(
              icon: Icon(
                Icons.home_outlined,
              ),
              activeIcon: Icon(
                Icons.home,
              ),
              label: 'Home',
            ),

            BottomNavigationBarItem(
              icon: Icon(
                Icons.person_outline,
              ),
              activeIcon: Icon(
                Icons.person,
              ),
              label: 'My Profile',
            ),

            BottomNavigationBarItem(
              icon: Icon(
                Icons.menu_book_outlined,
              ),
              activeIcon: Icon(
                Icons.menu_book,
              ),
              label: 'Journal',
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// HOME PAGE
// ==========================================

class HomePage extends StatelessWidget {
  final String userName;

  final VoidCallback onAddJournal;

  const HomePage({
    super.key,
    required this.userName,
    required this.onAddJournal,
  });

  // ==========================================
  // CURRENT USER JOURNALS
  // ==========================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getUserJournals() {
    User? currentUser =
        FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('journals')
        .where(
          'userId',
          isEqualTo: currentUser.uid,
        )
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            // ==================================
            // USER NAME
            // ==================================

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,

              children: [
                Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'Hello, $userName',

                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            Color(0xFF30352F),
                      ),
                    ),

                    const SizedBox(height: 6),

                    const Text(
                      'Welcome back to your journal',

                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),

                Container(
                  height: 48,
                  width: 48,

                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFDDEDD5),

                    borderRadius:
                        BorderRadius.circular(15),
                  ),

                  child: const Icon(
                    Icons.person_outline,

                    color:
                        Color(0xFF70AF61),

                    size: 28,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            // ==================================
            // QUOTE
            // ==================================

            Container(
              width: double.infinity,

              padding:
                  const EdgeInsets.all(22),

              decoration: BoxDecoration(
                color:
                    const Color(0xFFDDEDD5),

                borderRadius:
                    BorderRadius.circular(22),
              ),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: const [
                  Icon(
                    Icons.format_quote,

                    color:
                        Color(0xFF70AF61),

                    size: 32,
                  ),

                  SizedBox(height: 8),

                  Text(
                    'Keep a diary and one day it will keep you',

                    style: TextStyle(
                      fontSize: 21,
                      fontWeight:
                          FontWeight.bold,
                      height: 1.3,
                      color:
                          Color(0xFF30352F),
                    ),
                  ),

                  SizedBox(height: 10),

                  Text(
                    'Write • Reflect • Remember',

                    style: TextStyle(
                      fontSize: 13,
                      color:
                          Color(0xFF6C7868),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // ==================================
            // YOUR JOURNAL
            // ==================================

            const Text(
              'Your Journal',

              style: TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.bold,
                color:
                    Color(0xFF30352F),
              ),
            ),

            const SizedBox(height: 12),

            // ==================================
            // DYNAMIC JOURNAL COUNTS
            // ==================================

            StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream: getUserJournals(),

              builder: (context, snapshot) {

                int totalEntries = 0;
                int thisMonth = 0;

                if (snapshot.hasData) {
                  final journals =
                      snapshot.data!.docs;

                  totalEntries =
                      journals.length;

                  final now = DateTime.now();

                  for (var journal
                      in journals) {

                    final data =
                        journal.data();

                    if (data['date']
                        is Timestamp) {

                      final date =
                          (data['date']
                                  as Timestamp)
                              .toDate();

                      if (date.year ==
                              now.year &&
                          date.month ==
                              now.month) {
                        thisMonth++;
                      }
                    }
                  }
                }

                return Row(
                  children: [

                    Expanded(
                      child: _InfoCard(
                        icon:
                            Icons.menu_book,

                        number:
                            '$totalEntries',

                        title:
                            'Total Entries',

                        color:
                            const Color(
                                0xFFFFE6DE),
                      ),
                    ),

                    const SizedBox(
                        width: 12),

                    Expanded(
                      child: _InfoCard(
                        icon:
                            Icons.calendar_month,

                        number:
                            '$thisMonth',

                        title:
                            'This Month',

                        color:
                            const Color(
                                0xFFFFF0C7),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 25),

            // ==================================
            // QUICK ACTION
            // ==================================

            const Text(
              'Quick Action',

              style: TextStyle(
                fontSize: 20,
                fontWeight:
                    FontWeight.bold,
                color:
                    Color(0xFF30352F),
              ),
            ),

            const SizedBox(height: 12),

            GestureDetector(
              onTap: onAddJournal,

              child: Container(
                width: double.infinity,

                padding:
                    const EdgeInsets.all(18),

                decoration: BoxDecoration(
                  color: Colors.white,

                  borderRadius:
                      BorderRadius.circular(18),

                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset:
                          Offset(0, 3),
                    ),
                  ],
                ),

                child: Row(
                  children: [

                    Container(
                      height: 48,
                      width: 48,

                      decoration:
                          BoxDecoration(
                        color:
                            const Color(
                                0xFFFBE0EA),

                        borderRadius:
                            BorderRadius.circular(
                                14),
                      ),

                      child: const Icon(
                        Icons.add,

                        color:
                            Color(0xFFE94988),
                      ),
                    ),

                    const SizedBox(width: 15),

                    const Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment
                                .start,

                        children: [

                          Text(
                            'Write a new journal',

                            style: TextStyle(
                              fontSize: 16,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: 4),

                          Text(
                            'Capture your thoughts today',

                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Icon(
                      Icons.arrow_forward_ios,

                      size: 16,

                      color:
                          Colors.grey,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// INFO CARD
// ==========================================

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String number;
  final String title;
  final Color color;

  const _InfoCard({
    required this.icon,
    required this.number,
    required this.title,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: color,

        borderRadius:
            BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Icon(
            icon,

            color:
                const Color(0xFF555555),

            size: 23,
          ),

          const SizedBox(height: 12),

          Text(
            number,

            style: const TextStyle(
              fontSize: 25,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            title,

            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}