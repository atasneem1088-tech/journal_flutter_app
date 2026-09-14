import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import 'firebase_options.dart';
import 'app_theme_controller.dart';

import 'pages/signup_page.dart';
import 'pages/login_page.dart';
import 'pages/profile_page.dart';
import 'pages/collaboration_details_page.dart';
import 'pages/add_journal_page.dart';
import 'pages/journal_detail_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  runApp(const FirebaseBootstrap());
}

// ============================================================
// FIREBASE BOOTSTRAP
// ============================================================

class FirebaseBootstrap extends StatefulWidget {
  const FirebaseBootstrap({super.key});

  @override
  State<FirebaseBootstrap> createState() => _FirebaseBootstrapState();
}

class _FirebaseBootstrapState extends State<FirebaseBootstrap> {
  late final Future<FirebaseApp> _firebaseFuture;

  @override
  void initState() {
    super.initState();

    _firebaseFuture = Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).then((app) async {
      try {
        FirebaseFirestore.instance.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (e) {
        debugPrint('Firestore persistence error: $e');
      }

      await _initializeNotifications();

      return app;
    });
  }

  // ==========================================================
  // FIREBASE CLOUD MESSAGING
  // ==========================================================

  Future<void> _initializeNotifications() async {
    try {
      final messaging = FirebaseMessaging.instance;

      // Request notification permission
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint(
        'Notification permission: '
        '${settings.authorizationStatus}',
      );

      // Get FCM token
      final token = await messaging.getToken();

      debugPrint('FCM TOKEN: $token');

      // Save token for logged-in user
      final user = FirebaseAuth.instance.currentUser;

      if (user != null && token != null && token.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set(
          {
            'fcmToken': token,
          },
          SetOptions(merge: true),
        );

        debugPrint('FCM token saved for user: ${user.uid}');
      }

      // Token refresh
      FirebaseMessaging.instance.onTokenRefresh.listen(
        (newToken) async {
          debugPrint('New FCM TOKEN: $newToken');

          final currentUser = FirebaseAuth.instance.currentUser;

          if (currentUser == null) {
            return;
          }

          if (newToken.isEmpty) {
            return;
          }

          try {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .set(
              {
                'fcmToken': newToken,
              },
              SetOptions(merge: true),
            );

            debugPrint('New FCM token saved.');
          } catch (e) {
            debugPrint('Unable to save refreshed FCM token: $e');
          }
        },
      );

      // Foreground notification listener
      FirebaseMessaging.onMessage.listen(
        (RemoteMessage message) {
          debugPrint(
            'Foreground notification received.',
          );

          debugPrint(
            'Title: ${message.notification?.title}',
          );

          debugPrint(
            'Body: ${message.notification?.body}',
          );

          debugPrint(
            'Data: ${message.data}',
          );
        },
      );

      // When user taps a notification while app is in background
      FirebaseMessaging.onMessageOpenedApp.listen(
        (RemoteMessage message) {
          debugPrint(
            'Notification opened: ${message.notification?.title}',
          );

          debugPrint(
            'Notification data: ${message.data}',
          );
        },
      );

      // Check if app was opened from a terminated state
      final initialMessage = await messaging.getInitialMessage();

      if (initialMessage != null) {
        debugPrint(
          'App opened from notification: '
          '${initialMessage.notification?.title}',
        );

        debugPrint(
          'Initial notification data: '
          '${initialMessage.data}',
        );
      }
    } catch (e) {
      debugPrint(
        'FCM initialization error: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirebaseApp>(
      future: _firebaseFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 45,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Unable to start the app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mainText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return const MyApp();
      },
    );
  }
}
// ============================================================
// APP
// ============================================================

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppThemeController _themeController = AppThemeController.instance;

  @override
  void initState() {
    super.initState();

    _themeController.addListener(_themeChanged);
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    await _themeController.load();
  }

  void _themeChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _themeController.removeListener(_themeChanged);
    super.dispose();
  }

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
      supportedLocales: const [Locale('en')],
      theme: AppThemeController.lightTheme,
      darkTheme: AppThemeController.darkTheme,
      themeMode: _themeController.themeMode,
      home: const StartupPage(),
    );
  }
}

// ============================================================
// STARTUP PAGE
// ============================================================

class StartupPage extends StatefulWidget {
  const StartupPage({super.key});

  @override
  State<StartupPage> createState() => _StartupPageState();
}

class _StartupPageState extends State<StartupPage> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      checkStartup();
    });
  }

  Future<void> checkStartup() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final bool hasUsedApp = prefs.getBool('hasUsedApp') ?? false;

      if (!mounted) return;

      setState(() {
        _checking = false;
      });

      if (!hasUsedApp) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SignupPage()),
        );
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (e) {
      debugPrint('Startup error: $e');

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const SignupPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: AnimatedOpacity(
          opacity: _checking ? 1 : 0,
          duration: const Duration(milliseconds: 150),
          child: const SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MAIN PAGE
// ============================================================

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int currentIndex = 0;

  void changeTab(int index) {
    if (!mounted) return;

    setState(() {
      currentIndex = index;
    });
  }

  Future<void> openAddJournal() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddJournalPage()));

    if (!mounted) return;

    setState(() {
      currentIndex = 0;
    });
  }

  void handleBack() {
    if (currentIndex != 0) {
      setState(() {
        currentIndex = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        handleBack();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.inputBackgroundDark
                : AppColors.inputBackground,
            border: Border(
              top: BorderSide(
                color: isDark ? AppColors.borderDark : AppColors.border,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: _bottomItem(
                      index: 0,
                      icon: LucideIcons.notebookText,
                      label: 'Journal',
                    ),
                  ),
                  Expanded(
                    child: _bottomItem(
                      index: 1,
                      icon: LucideIcons.circleUserRound,
                      label: 'Profile',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = currentIndex == index;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final selectedBackground = isDark
        ? AppColors.primaryDark
        : AppColors.softAccent;

    final selectedColor = isDark
        ? AppColors.mainTextDark
        : AppColors.primaryDark;

    final normalColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    return GestureDetector(
      onTap: () => changeTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 5),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? selectedBackground : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: selected ? 20 : 19,
              color: selected ? selectedColor : normalColor,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? selectedColor : normalColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HOME PAGE
// ============================================================

class HomePage extends StatefulWidget {
  final VoidCallback onAddJournal;
  final VoidCallback onProfileTap;

  const HomePage({
    super.key,
    required this.onAddJournal,
    required this.onProfileTap,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String userName = 'User';

  final Map<String, String> _userNameCache = {};

  // ==========================================================
  // JOURNAL STREAM
  // ==========================================================

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _journalsStream;

  String _namesFutureSignature = '';
  Future<void>? _namesFuture;

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';

  // ==========================================================
  // GEMINI
  // ==========================================================

  late final GenerativeModel _polishModel;

  final ValueNotifier<String?> _polishingJournalId = ValueNotifier<String?>(
    null,
  );

  // ==========================================================
  // FILTERS
  // ==========================================================

  static const List<String> _folderOptions = [
    'General',
    'Personal',
    'Work',
    'Travel',
    'Ideas',
    'Gratitude',
  ];

  static const List<String> _moodOptions = [
    '😊 Happy',
    '😌 Calm',
    '🎉 Excited',
    '🙏 Grateful',
    '🤔 Thoughtful',
    '😢 Sad',
    '😴 Tired',
    '😡 Angry',
  ];

  static const List<Color> _tileColors = [
    Color(0xFF6E8F73),
    Color(0xFF8B7BA8),
    Color(0xFFC98A4B),
    AppColors.primary,
    AppColors.accent,
  ];

  String? _folderFilter;
  String? _moodFilter;

  @override
  void initState() {
    super.initState();

    final apiKey = dotenv.env['GEMINI_API_KEY'];

    _polishModel = GenerativeModel(
      model: 'gemini-3.5-flash',
      apiKey: apiKey ?? '',
      generationConfig: GenerationConfig(maxOutputTokens: 1000),
    );

    // ========================================================
    // IMPORTANT:
    // This stream reads ALL journals from Firestore.
    // There is NO userId filter here.
    // ========================================================

    _journalsStream = FirebaseFirestore.instance
        .collection('journals')
        .orderBy('date', descending: true)
        .snapshots();

    _initializeHome();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _polishingJournalId.dispose();
    super.dispose();
  }

  // ==========================================================
  // INITIALIZE HOME
  // ==========================================================

  Future<void> _initializeHome() async {
    await _loadCachedName();
    await _fetchUserName();
  }

  Future<void> _loadCachedName() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final cached = prefs.getString('userName');

      if (cached != null && cached.trim().isNotEmpty && mounted) {
        final name = cached.trim();

        _userNameCache[FirebaseAuth.instance.currentUser?.uid ?? ''] = name;

        setState(() {
          userName = name;
        });
      }
    } catch (e) {
      debugPrint('Cached name error: $e');
    }
  }

  Future<void> _fetchUserName() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final name = doc.data()?['name']?.toString().trim();

      if (name != null && name.isNotEmpty) {
        _userNameCache[user.uid] = name;

        final prefs = await SharedPreferences.getInstance();

        await prefs.setString('userName', name);

        if (mounted) {
          setState(() {
            userName = name;
          });
        }
      }
    } catch (e) {
      debugPrint('Fetch current user name error: $e');
    }
  }

  // ==========================================================
  // DESCRIPTION
  // ==========================================================

  String getDisplayDescription(dynamic value) {
    if (value == null) return '';

    final text = value.toString().trim();

    if (text.isEmpty) return '';

    try {
      final decoded = jsonDecode(text);

      if (decoded is List) {
        final buffer = StringBuffer();

        for (final item in decoded) {
          if (item is Map && item['insert'] != null) {
            buffer.write(item['insert'].toString());
          }
        }

        return buffer.toString().replaceAll('\n', ' ').trim();
      }
    } catch (_) {}

    return text.replaceAll('\n', ' ').trim();
  }

  // ==========================================================
  // LOAD ALL JOURNAL OWNER NAMES
  // ==========================================================

  Future<void> _loadNamesForJournals(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> journals,
  ) async {
    try {
      final Set<String> userIds = {};

      for (final document in journals) {
        final data = document.data();

        final uid = data['userId']?.toString().trim() ?? '';

        if (uid.isNotEmpty) {
          userIds.add(uid);
        }
      }

      if (userIds.isEmpty) return;

      await Future.wait(userIds.map((uid) => _loadJournalUserName(uid)));
    } catch (e) {
      debugPrint('Load journal owner names error: $e');
    }
  }

  Future<void> _loadJournalUserName(String userId) async {
    if (userId.isEmpty) return;

    final existing = _userNameCache[userId];

    if (existing != null && existing.trim().isNotEmpty) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();

      final cached = prefs.getString('journalUserName_$userId');

      if (cached != null && cached.trim().isNotEmpty) {
        _userNameCache[userId] = cached.trim();
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      final name = doc.data()?['name']?.toString().trim();

      if (name != null && name.isNotEmpty) {
        _userNameCache[userId] = name;

        await prefs.setString('journalUserName_$userId', name);
      }
    } catch (e) {
      debugPrint('Journal user name error: $e');
    }
  }

  Future<void> _ensureNamesLoaded(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> journals,
  ) {
    final signature = journals
        .map((doc) {
          final data = doc.data();

          return '${doc.id}:${data['userId'] ?? ''}';
        })
        .join('|');

    if (signature.isEmpty) {
      return Future.value();
    }

    if (_namesFutureSignature == signature && _namesFuture != null) {
      return _namesFuture!;
    }

    _namesFutureSignature = signature;

    _namesFuture = _loadNamesForJournals(journals);

    return _namesFuture!;
  }

  String _getJournalUserName(String userId) {
    if (userId.isEmpty) {
      return 'User';
    }

    final name = _userNameCache[userId];

    if (name != null && name.trim().isNotEmpty) {
      return name;
    }

    return 'User';
  }

  // ==========================================================
  // COLLABORATORS
  // ==========================================================

  List<String> getCollaborators(Map<String, dynamic> journal) {
    final rawCollaborators = journal['collaborators'];

    if (rawCollaborators is! List) {
      return [];
    }

    return rawCollaborators
        .map((item) => item.toString().trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
  }

  Future<void> openCollaborators(
    BuildContext context, {
    required String journalId,
    required String title,
    required String ownerId,
    required List<String> collaborators,
  }) async {
    if (journalId.isEmpty || collaborators.isEmpty) {
      return;
    }

    final ownerName = _getJournalUserName(ownerId);

    if (!context.mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CollaborationDetailsPage(
          journalId: journalId,
          title: title,
          ownerId: ownerId,
          ownerName: ownerName,
          collaborators: collaborators,
        ),
      ),
    );
  }

  // ==========================================================
  // POLISH JOURNAL
  // ==========================================================

  Future<void> _polishJournal({
    required String journalId,
    required String title,
    required String originalText,
  }) async {
    if (journalId.isEmpty || originalText.trim().isEmpty) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    // ========================================================
    // OWNER-ONLY SECURITY CHECK
    // ========================================================

    try {
      final journalSnapshot = await FirebaseFirestore.instance
          .collection('journals')
          .doc(journalId)
          .get();

      if (!journalSnapshot.exists) {
        return;
      }

      final journalData = journalSnapshot.data();

      final ownerId = journalData?['userId']?.toString() ?? '';

      if (ownerId != user.uid) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You can only polish your own journal.'),
          ),
        );

        return;
      }
    } catch (e) {
      debugPrint('Owner check error: $e');
      return;
    }

    final apiKey = dotenv.env['GEMINI_API_KEY'];

    if (apiKey == null || apiKey.trim().isEmpty) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gemini API key is missing.')),
      );

      return;
    }

    if (_polishingJournalId.value != null) {
      return;
    }

    _polishingJournalId.value = journalId;

    await _showPolishingDialog(
      journalId: journalId,
      title: title,
      originalText: originalText,
    );

    if (mounted && _polishingJournalId.value == journalId) {
      _polishingJournalId.value = null;
    }
  }

  Future<void> _showPolishingDialog({
    required String journalId,
    required String title,
    required String originalText,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    String polishedText = '';
    bool isLoading = true;
    String? errorMessage;
    bool requestStarted = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            if (!requestStarted) {
              requestStarted = true;

              Future.microtask(() async {
                try {
                  const prompt = '''
You are a professional journal writing editor.

Polish the user's journal entry ONLY.

Improve:
- grammar
- spelling
- vocabulary
- punctuation
- sentence structure
- awkward phrasing
- unnecessary repetition
- clarity

CRITICAL RULES:
- Do NOT change the meaning.
- Do NOT change the story.
- Do NOT change facts.
- Do NOT add new information.
- Do NOT remove meaningful information.
- Do NOT change the user's emotions.
- Do NOT change the user's thoughts.
- Do NOT change the user's feelings.
- Do NOT change the user's tone.
- Do NOT change the user's intent.
- Do NOT invent anything.
- Keep the original personality and message.
- Return ONLY the polished journal text.
''';

                  final response = await _polishModel
                      .generateContent([
                        Content.text(
                          '$prompt\n\n'
                          'Journal Title: $title\n\n'
                          'Original Journal:\n$originalText',
                        ),
                      ])
                      .timeout(const Duration(seconds: 45));

                  final result = response.text?.trim() ?? '';

                  if (result.isEmpty) {
                    throw Exception('AI returned an empty response.');
                  }

                  if (!dialogContext.mounted) {
                    return;
                  }

                  setDialogState(() {
                    polishedText = result;
                    isLoading = false;
                  });
                } catch (e) {
                  debugPrint('Polish journal error: $e');

                  if (!dialogContext.mounted) {
                    return;
                  }

                  setDialogState(() {
                    isLoading = false;
                    errorMessage =
                        'Unable to polish journal. Please try again.';
                  });
                }
              });
            }

            return AlertDialog(
              backgroundColor: backgroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Row(
                children: [
                  Container(
                    height: 40,
                    width: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.softAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: AppColors.primaryDark,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isLoading
                          ? 'Polishing Journal'
                          : errorMessage != null
                          ? 'Polish Journal'
                          : 'Polished Journal',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 500,
                child: SingleChildScrollView(
                  child: isLoading
                      ? _polishingLoadingContent(secondaryColor, textColor)
                      : errorMessage != null
                      ? _polishingErrorContent(errorMessage!, secondaryColor)
                      : _polishedResultContent(
                          originalText,
                          polishedText,
                          cardColor,
                          textColor,
                          secondaryColor,
                        ),
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: isLoading
                  ? []
                  : errorMessage != null
                  ? [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Close'),
                      ),
                    ]
                  : [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Keep Original'),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(dialogContext);

                          await _savePolishedJournal(
                            journalId: journalId,
                            polishedText: polishedText,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Use Polished'),
                      ),
                    ],
            );
          },
        );
      },
    );
  }

  Widget _polishingLoadingContent(Color secondaryColor, Color textColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 38,
            height: 38,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Polishing your journal...',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Improving grammar and clarity while keeping your original meaning.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.45, color: secondaryColor),
          ),
        ],
      ),
    );
  }

  Widget _polishingErrorContent(String message, Color secondaryColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: Colors.redAccent.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              color: Colors.redAccent,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: secondaryColor),
          ),
        ],
      ),
    );
  }

  Widget _polishedResultContent(
    String originalText,
    String polishedText,
    Color cardColor,
    Color textColor,
    Color secondaryColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AI improved your writing without changing your meaning.',
          style: TextStyle(fontSize: 12, color: secondaryColor),
        ),
        const SizedBox(height: 18),
        Text(
          'Original',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: secondaryColor,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(
            originalText,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: secondaryColor,
            ),
          ),
        ),
        const SizedBox(height: 15),
        Text(
          'Polished Version',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryDark,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.softAccent,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.primary.withOpacity(0.25)),
          ),
          child: Text(
            polishedText,
            style: TextStyle(fontSize: 12.5, height: 1.5, color: textColor),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // SAVE POLISHED JOURNAL
  // ==========================================================

  Future<void> _savePolishedJournal({
    required String journalId,
    required String polishedText,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final journalRef = FirebaseFirestore.instance
          .collection('journals')
          .doc(journalId);

      final journalSnapshot = await journalRef.get();

      if (!journalSnapshot.exists) {
        throw Exception('Journal not found.');
      }

      final data = journalSnapshot.data();

      if (data == null) {
        throw Exception('Journal data not found.');
      }

      final ownerId = data['userId']?.toString() ?? '';

      // ========================================================
      // ONLY OWNER CAN SAVE POLISHED VERSION
      // ========================================================

      if (ownerId != user.uid) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('You can only polish your own journal.'),
          ),
        );

        return;
      }

      final richDescription = jsonEncode([
        {'insert': '$polishedText\n'},
      ]);

      // ========================================================
      // UPDATE SAME JOURNAL
      // No second / duplicate journal is created.
      // ========================================================

      await journalRef.update({
        'description': richDescription,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': user.uid,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✨ Journal polished successfully.')),
      );
    } catch (e) {
      debugPrint('Save polished journal error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save polished journal.')),
      );
    }
  }

  // ==========================================================
  // LIKES
  // ==========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> getLikes(String journalId) {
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

  // ==========================================================
  // COMMENTS
  // ==========================================================

  Future<void> showComments(BuildContext context, String journalId) async {
    final controller = TextEditingController();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark ? AppColors.borderDark : AppColors.border;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .65,
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(
                      'Comments',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                      },
                      icon: Icon(Icons.close_rounded, color: secondaryColor),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('journals')
                        .doc(journalId)
                        .collection('comments')
                        .orderBy('createdAt', descending: false)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.primary,
                          ),
                        );
                      }

                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            'Unable to load comments.',
                            style: TextStyle(color: secondaryColor),
                          ),
                        );
                      }

                      final comments = snapshot.data?.docs ?? [];

                      if (comments.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                height: 60,
                                width: 60,
                                decoration: const BoxDecoration(
                                  color: AppColors.softAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No comments yet',
                                style: TextStyle(color: secondaryColor),
                              ),
                            ],
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final comment = comments[index].data();

                          final name =
                              comment['userName']?.toString() ?? 'User';

                          final text = comment['text']?.toString() ?? '';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  text,
                                  style: TextStyle(
                                    color: secondaryColor,
                                    height: 1.4,
                                  ),
                                ),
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
                        cursorColor: AppColors.primary,
                        decoration: InputDecoration(
                          hintText: 'Write a comment...',
                          filled: true,
                          fillColor: cardColor,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 51,
                      width: 51,
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: IconButton(
                        onPressed: () async {
                          final text = controller.text.trim();

                          if (text.isEmpty) {
                            return;
                          }

                          final user = FirebaseAuth.instance.currentUser;

                          if (user == null) {
                            return;
                          }

                          String name = 'User';

                          try {
                            final userDoc = await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .get();

                            name =
                                userDoc.data()?['name']?.toString() ?? 'User';
                          } catch (_) {}

                          try {
                            await FirebaseFirestore.instance
                                .collection('journals')
                                .doc(journalId)
                                .collection('comments')
                                .add({
                                  'userId': user.uid,
                                  'userName': name,
                                  'text': text,
                                  'createdAt': FieldValue.serverTimestamp(),
                                });

                            controller.clear();
                          } catch (e) {
                            debugPrint('Comment error: $e');
                          }
                        },
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 19,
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

  // ==========================================================
  // JOURNAL DETAIL
  // ==========================================================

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

  // ==========================================================
  // FILTER MENU
  // ==========================================================

  void _openFilterMenu({
    required BuildContext context,
    required String label,
    required List<String> options,
    required String? currentValue,
    required ValueChanged<String?> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.inputBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.mainText,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _filterOptionChip(
                      text: 'All',
                      selected: currentValue == null,
                      onTap: () {
                        onSelected(null);
                        Navigator.pop(sheetContext);
                      },
                    ),
                    ...options.map(
                      (option) => _filterOptionChip(
                        text: option,
                        selected: currentValue == option,
                        onTap: () {
                          onSelected(option);
                          Navigator.pop(sheetContext);
                        },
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
  }

  Widget _filterOptionChip({
    required String text,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryDark : AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primaryDark : AppColors.border,
          ),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : AppColors.mainText,
          ),
        ),
      ),
    );
  }

  Widget _dropdownFilterChip({
    required IconData icon,
    required String label,
    required String? value,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.inputBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.primaryDark),
            const SizedBox(width: 5),
            Text(
              value ?? label,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.mainText,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Color _colorForFolder(String folder) {
    final index = folder.hashCode.abs() % _tileColors.length;

    return _tileColors[index];
  }

  // ==========================================================
  // HOME UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.background;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark ? AppColors.borderDark : AppColors.border;

    return Container(
      color: backgroundColor,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // =================================================
            // HEADER
            // =================================================
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'MY JOURNAL',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 10,
                                  letterSpacing: 2.0,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                userName == 'User'
                                    ? 'Hello'
                                    : 'Hello, $userName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: widget.onProfileTap,
                            borderRadius: BorderRadius.circular(50),
                            child: Container(
                              height: 44,
                              width: 44,
                              decoration: const BoxDecoration(
                                color: AppColors.softAccent,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.primaryDark,
                                size: 23,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // SEARCH
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: TextField(
                        controller: _searchController,
                        cursorColor: AppColors.primary,
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value.trim().toLowerCase();
                          });
                        },
                        style: TextStyle(fontSize: 13.5, color: textColor),
                        decoration: InputDecoration(
                          hintText: 'Search an entry',
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: secondaryColor,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: secondaryColor,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // FILTERS
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _dropdownFilterChip(
                            icon: Icons.folder_outlined,
                            label: 'Folders',
                            value: _folderFilter,
                            onTap: () {
                              _openFilterMenu(
                                context: context,
                                label: 'Folder',
                                options: _folderOptions,
                                currentValue: _folderFilter,
                                onSelected: (v) {
                                  setState(() {
                                    _folderFilter = v;
                                  });
                                },
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          _dropdownFilterChip(
                            icon: Icons.mood_outlined,
                            label: 'Mood',
                            value: _moodFilter,
                            onTap: () {
                              _openFilterMenu(
                                context: context,
                                label: 'Mood',
                                options: _moodOptions,
                                currentValue: _moodFilter,
                                onSelected: (v) {
                                  setState(() {
                                    _moodFilter = v;
                                  });
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // =================================================
            // WRITE CARD
            // =================================================
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onAddJournal,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 40,
                            width: 40,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.edit_note_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              "What's on your mind today?",
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.add_circle_outline_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // =================================================
            // JOURNALS
            // =================================================
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _journalsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
                      child: Column(
                        children: [
                          _sectionHeader(textColor, secondaryColor),
                          const SizedBox(height: 15),
                          _emptyState(
                            context,
                            message: 'No journals available right now.',
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _sectionHeader(textColor, secondaryColor),
                        const SizedBox(height: 13),
                        _journalLoadingCard(
                          cardColor,
                          borderColor,
                          secondaryColor,
                        ),
                        _journalLoadingCard(
                          cardColor,
                          borderColor,
                          secondaryColor,
                        ),
                      ]),
                    ),
                  );
                }

                // =================================================
                // ALL JOURNALS
                // =================================================

                final allJournals = snapshot.data?.docs ?? [];

                final journals = allJournals.where((doc) {
                  final data = doc.data();

                  final folder = data['folder']?.toString() ?? 'General';

                  final mood = data['mood']?.toString() ?? '';

                  final title = (data['title']?.toString() ?? '').toLowerCase();

                  // NO Draft / Published visibility check.
                  // Every journal returned by Firestore can
                  // appear here.

                  if (_folderFilter != null && _folderFilter != folder) {
                    return false;
                  }

                  if (_moodFilter != null && _moodFilter != mood) {
                    return false;
                  }

                  if (_searchQuery.isNotEmpty &&
                      !title.contains(_searchQuery)) {
                    return false;
                  }

                  return true;
                }).toList();

                // Latest 5 journals from ALL users.
                final latestJournals = journals.take(5).toList();

                if (latestJournals.isEmpty) {
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        _sectionHeader(textColor, secondaryColor),
                        const SizedBox(height: 13),
                        _emptyState(
                          context,
                          message:
                              (_folderFilter != null ||
                                  _moodFilter != null ||
                                  _searchQuery.isNotEmpty)
                              ? 'No journals match these filters.'
                              : 'Create your first journal entry.',
                        ),
                      ]),
                    ),
                  );
                }

                final namesFuture = _ensureNamesLoaded(latestJournals);

                return FutureBuilder<void>(
                  future: namesFuture,
                  builder: (context, nameSnapshot) {
                    if (nameSnapshot.connectionState != ConnectionState.done) {
                      return SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            _sectionHeader(textColor, secondaryColor),
                            const SizedBox(height: 13),
                            ...latestJournals.map(
                              (_) => _journalLoadingCard(
                                cardColor,
                                borderColor,
                                secondaryColor,
                              ),
                            ),
                          ]),
                        ),
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 25),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _sectionHeader(textColor, secondaryColor),
                          const SizedBox(height: 13),

                          ...latestJournals.map((document) {
                            final journal = document.data();

                            final journalId = document.id;

                            final title = journal['title']?.toString() ?? '';

                            final description = getDisplayDescription(
                              journal['description'],
                            );

                            final userId =
                                journal['userId']?.toString().trim() ?? '';

                            final collaborators = getCollaborators(journal);

                            final folder =
                                journal['folder']?.toString() ?? 'General';

                            final mood = journal['mood']?.toString() ?? '';

                            String date = '';

                            final rawDate = journal['date'];

                            if (rawDate is Timestamp) {
                              final dateTime = rawDate.toDate();

                              date =
                                  '${dateTime.day}/${dateTime.month}/${dateTime.year}';
                            }

                            final name = _getJournalUserName(userId);

                            return _journalCard(
                              context: context,
                              journalId: journalId,
                              name: name,
                              title: title,
                              description: description,
                              date: date,
                              folder: folder,
                              mood: mood,
                              collaborators: collaborators,
                              ownerId: userId,
                            );
                          }),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // JOURNAL LOADING CARD
  // ==========================================================

  Widget _journalLoadingCard(
    Color cardColor,
    Color borderColor,
    Color secondaryColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: secondaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 13,
                      width: 150,
                      decoration: BoxDecoration(
                        color: secondaryColor.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Container(
                      height: 10,
                      width: 90,
                      decoration: BoxDecoration(
                        color: secondaryColor.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            height: 10,
            width: double.infinity,
            decoration: BoxDecoration(
              color: secondaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 10,
            width: 220,
            decoration: BoxDecoration(
              color: secondaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 8,
            width: 130,
            decoration: BoxDecoration(
              color: secondaryColor.withOpacity(0.07),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SECTION HEADER
  // ==========================================================

  Widget _sectionHeader(Color textColor, Color secondaryColor) {
    return Row(
      children: [
        Icon(Icons.menu_book_outlined, size: 18, color: AppColors.primaryDark),
        const SizedBox(width: 7),
        Text(
          'Recent Entries',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const Spacer(),
        Text(
          'View all',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // JOURNAL CARD
  // ==========================================================

  Widget _journalCard({
    required BuildContext context,
    required String journalId,
    required String name,
    required String title,
    required String description,
    required String date,
    required String folder,
    required String mood,
    required List<String> collaborators,
    required String ownerId,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final cardColor = isDark
        ? AppColors.inputBackgroundDark
        : AppColors.inputBackground;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    final borderColor = isDark ? AppColors.borderDark : AppColors.border;

    String firstLine = description.replaceAll('\n', ' ').trim();

    if (firstLine.isEmpty) {
      firstLine = 'No description';
    }

    final collaboratorCount = collaborators.length;

    final tileColor = _colorForFolder(folder);

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    final isOwner = ownerId.isNotEmpty && ownerId == currentUserId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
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
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =================================================
                // CARD HEADER
                // =================================================
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 44,
                      width: 44,
                      decoration: BoxDecoration(
                        color: tileColor.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.menu_book_rounded,
                        color: tileColor,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title.isEmpty ? 'Untitled Journal' : title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: textColor,
                                  ),
                                ),
                              ),
                              if (date.isNotEmpty)
                                Text(
                                  date,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: secondaryColor,
                                  ),
                                ),
                            ],
                          ),

                          const SizedBox(height: 5),

                          // ONLY MOOD IS SHOWN.
                          // Draft/Published status is removed.
                          if (mood.isNotEmpty)
                            _pillBadge(
                              text: mood,
                              dotColor: null,
                              textColor: secondaryColor,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // =================================================
                // DESCRIPTION
                // =================================================
                Text(
                  firstLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: secondaryColor,
                  ),
                ),

                const SizedBox(height: 12),

                Divider(height: 1, color: borderColor),

                const SizedBox(height: 3),

                // =================================================
                // ACTIONS
                // =================================================
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // OWNER NAME
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: secondaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),

                      const SizedBox(width: 8),

                      // =================================================
                      // LIKE
                      // =================================================
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: getLikes(journalId),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.docs.length ?? 0;

                          return FutureBuilder<bool>(
                            future: isLiked(journalId),
                            builder: (context, likedSnapshot) {
                              final liked = likedSnapshot.data ?? false;

                              return _actionButton(
                                icon: liked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                label: '$count',
                                color: liked
                                    ? Colors.redAccent
                                    : secondaryColor,
                                onTap: () {
                                  toggleLike(journalId);
                                },
                              );
                            },
                          );
                        },
                      ),

                      // =================================================
                      // COMMENTS
                      // =================================================
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('journals')
                            .doc(journalId)
                            .collection('comments')
                            .snapshots(),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.docs.length ?? 0;

                          return _actionButton(
                            icon: Icons.chat_bubble_outline_rounded,
                            label: '$count',
                            color: secondaryColor,
                            onTap: () {
                              showComments(context, journalId);
                            },
                          );
                        },
                      ),

                      // =================================================
                      // COLLABORATORS
                      // =================================================
                      if (collaboratorCount > 0)
                        InkWell(
                          onTap: () {
                            openCollaborators(
                              context,
                              journalId: journalId,
                              title: title.isEmpty ? 'Untitled Journal' : title,
                              ownerId: ownerId,
                              collaborators: collaborators,
                            );
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.people_outline_rounded,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$collaboratorCount',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // =================================================
                      // POLISH
                      //
                      // IMPORTANT:
                      // Only the OWNER sees this button.
                      //
                      // Collaborators do NOT see it.
                      // Other users do NOT see it.
                      // =================================================
                      if (isOwner)
                        ValueListenableBuilder<String?>(
                          valueListenable: _polishingJournalId,
                          builder: (context, polishingId, child) {
                            final isThisJournalPolishing =
                                polishingId == journalId;

                            return InkWell(
                              onTap: polishingId != null
                                  ? null
                                  : () {
                                      _polishJournal(
                                        journalId: journalId,
                                        title: title,
                                        originalText: description,
                                      );
                                    },
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                margin: const EdgeInsets.only(left: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.softAccent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isThisJournalPolishing)
                                      const SizedBox(
                                        width: 13,
                                        height: 13,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 1.8,
                                          color: AppColors.primaryDark,
                                        ),
                                      )
                                    else
                                      const Icon(
                                        Icons.auto_awesome,
                                        size: 14,
                                        color: AppColors.primaryDark,
                                      ),
                                    const SizedBox(width: 4),
                                    const Text(
                                      'Polish',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                      const SizedBox(width: 2),

                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // PILL BADGE
  // ==========================================================

  Widget _pillBadge({
    required String text,
    required Color? dotColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.softAccent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // ACTION BUTTON
  // ==========================================================

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // EMPTY STATE
  // ==========================================================

  Widget _emptyState(
    BuildContext context, {
    String message = 'Create your first journal entry.',
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final textColor = isDark ? AppColors.mainTextDark : AppColors.mainText;

    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 34),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.inputBackgroundDark
            : AppColors.inputBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 76,
            width: 76,
            decoration: const BoxDecoration(
              color: AppColors.softAccent,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book_outlined,
              size: 34,
              color: AppColors.primaryDark,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            'No journals yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: secondaryColor,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: widget.onAddJournal,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text(
                'Create Journal',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryDark,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 19),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
