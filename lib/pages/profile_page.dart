import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../app_theme_controller.dart';
import 'add_journal_page.dart';
import 'collaboration_requests_page.dart';
import 'follow_requests_page.dart';
import 'journal_detail_page.dart';
import 'login_page.dart';
import 'messages_page.dart';
import 'notifications_page.dart';
import 'followers_page.dart';
import 'following_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const Color primaryGreen = AppColors.primaryDark;
  static const Color backgroundColor = AppColors.background;

  // =========================================================
  // SETTINGS VARIABLES
  // =========================================================

  bool _notificationsEnabled = true;
  String _privacyMode = 'Everyone';
  String _appearanceMode = 'Light';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // =========================================================
  // LOAD SETTINGS
  // =========================================================

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (!mounted) return;

      setState(() {
        _notificationsEnabled =
            prefs.getBool('notificationsEnabled') ?? true;

        _privacyMode =
            prefs.getString('privacyMode') ?? 'Everyone';

        _appearanceMode =
            prefs.getString('appearanceMode') ?? 'Light';
      });
    } catch (e) {
      debugPrint('Load settings error: $e');
    }
  }

  // =========================================================
  // NOTIFICATIONS SETTINGS
  // =========================================================

  Future<void> _setNotifications(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool('notificationsEnabled', value);

      if (!mounted) return;

      setState(() {
        _notificationsEnabled = value;
      });
    } catch (e) {
      debugPrint('Notification settings error: $e');
    }
  }

  // =========================================================
  // PRIVACY
  // =========================================================

  Future<void> _setPrivacy(String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('privacyMode', value);

      if (!mounted) return;

      setState(() {
        _privacyMode = value;
      });
    } catch (e) {
      debugPrint('Privacy settings error: $e');
    }
  }

  // =========================================================
  // APPEARANCE
  // =========================================================

  Future<void> _setAppearance(String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('appearanceMode', value);

      if (!mounted) return;

      setState(() {
        _appearanceMode = value;
      });

      if (value == 'Dark') {
        await AppThemeController.instance.setThemeMode(
          ThemeMode.dark,
        );
      } else if (value == 'System') {
        await AppThemeController.instance.setThemeMode(
          ThemeMode.system,
        );
      } else {
        await AppThemeController.instance.setThemeMode(
          ThemeMode.light,
        );
      }
    } catch (e) {
      debugPrint('Appearance settings error: $e');
    }
  }

  // =========================================================
  // PROFILE STREAM
  // =========================================================

  Stream<DocumentSnapshot<Map<String, dynamic>>> profileStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .snapshots();
  }

  // =========================================================
  // USER JOURNALS STREAM
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> userJournalsStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('journals')
        .where('userId', isEqualTo: user.uid)
        .snapshots();
  }

  // =========================================================
  // COLLABORATION REQUESTS STREAM
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      collaborationRequestsStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('collaborationRequests')
        .where('receiverId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // =========================================================
  // FOLLOW REQUESTS STREAM
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      followRequestsStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('followRequests')
        .where('receiverId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .snapshots();
  }

  // =========================================================
  // UNREAD NOTIFICATIONS STREAM
  // =========================================================

  Stream<QuerySnapshot<Map<String, dynamic>>>
      unreadNotificationsStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots();
  }

  // =========================================================
  // UNREAD MESSAGES STREAM
  // =========================================================

  Stream<int> unreadMessagesStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return _firestore
        .collectionGroup('messages')
        .where('receiverId', isEqualTo: user.uid)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // =========================================================
  // OPEN NOTIFICATIONS
  // =========================================================

  void openNotifications() {
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationsPage(),
      ),
    );
  }

  // =========================================================
  // OPEN FOLLOW REQUESTS
  // =========================================================

  void openFollowRequests() {
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const FollowRequestsPage(),
      ),
    );
  }

  // =========================================================
  // DESCRIPTION FORMAT
  // =========================================================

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

        return buffer
            .toString()
            .replaceAll('\n', ' ')
            .trim();
      }
    } catch (_) {}

    return text.replaceAll('\n', ' ').trim();
  }

  // =========================================================
  // RECEIVED LIKES
  // =========================================================

  Stream<int> receivedLikesStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return _firestore
        .collection('journals')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .asyncMap((snapshot) async {
      int totalLikes = 0;

      for (final journal in snapshot.docs) {
        final likesSnapshot = await _firestore
            .collection('journals')
            .doc(journal.id)
            .collection('likes')
            .get();

        totalLikes += likesSnapshot.size;
      }

      return totalLikes;
    });
  }

  // =========================================================
  // EDIT JOURNAL
  // =========================================================

  Future<void> editJournal(
    String journalId,
    Map<String, dynamic> journal,
  ) async {
    final user = _auth.currentUser;

    if (user == null) return;

    final ownerId =
        journal['userId']?.toString().trim() ?? '';

    final dynamic collaboratorsData =
        journal['collaborators'];

    final List<String> collaborators =
        collaboratorsData is List
            ? collaboratorsData
                .map((id) => id.toString().trim())
                .where((id) => id.isNotEmpty)
                .toSet()
                .toList()
            : <String>[];

    final bool isOwner = ownerId == user.uid;

    final bool isCollaborator =
        collaborators.contains(user.uid);

    if (!isOwner && !isCollaborator) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You do not have permission to edit this journal.',
          ),
        ),
      );

      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddJournalPage(
          oldId: journalId,
          oldTitle: journal['title']?.toString() ?? '',
          oldDescription:
              journal['description']?.toString() ?? '',
          oldDate: formatEditDate(journal['date']),
        ),
      ),
    );
  }

  // =========================================================
  // FORMAT EDIT DATE
  // =========================================================

  String formatEditDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value != null) {
      try {
        date = DateTime.parse(value.toString());
      } catch (_) {}
    }

    if (date == null) return '';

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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // =========================================================
  // DELETE JOURNAL
  // =========================================================

  Future<void> deleteJournal(
    String journalId,
    Map<String, dynamic> journal,
  ) async {
    final user = _auth.currentUser;

    if (user == null) return;

    final ownerId =
        journal['userId']?.toString().trim() ?? '';

    if (ownerId != user.uid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Only the owner can delete this journal.',
          ),
        ),
      );

      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Delete Journal',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to delete this journal?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await _firestore
          .collection('journals')
          .doc(journalId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Journal deleted successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error deleting journal: $e',
          ),
        ),
      );
    }
  }

  // =========================================================
  // SIGN OUT
  // =========================================================

  Future<void> signOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Sign Out',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to sign out?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );

    if (shouldSignOut != true) return;

    await _auth.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
      (route) => false,
    );
  }

  // =========================================================
  // JOURNAL DATE
  // =========================================================

  String formatJournalDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    } else if (value != null) {
      try {
        date = DateTime.parse(value.toString());
      } catch (_) {}
    }

    if (date == null) return '';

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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  // =========================================================
  // OPEN COLLABORATION REQUESTS
  // =========================================================

  void openCollaborationRequests() {
    final user = _auth.currentUser;

    if (user == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CollaborationRequestPage(
          userId: user.uid,
        ),
      ),
    );
  }

  // =========================================================
  // USERNAME
  // =========================================================

  String getUsername(
    Map<String, dynamic> profileData,
    String name,
  ) {
    final savedUsername =
        profileData['username']?.toString().trim();

    if (savedUsername != null &&
        savedUsername.isNotEmpty) {
      return savedUsername;
    }

    if (name.isEmpty || name == 'User') {
      return 'User';
    }

    return name.replaceAll(' ', '');
  }

  // =========================================================
  // EDIT PROFILE
  // =========================================================

  Future<void> showEditProfileDialog(
    Map<String, dynamic> profileData,
  ) async {
    final user = _auth.currentUser;

    if (user == null) return;

    final nameController = TextEditingController(
      text: profileData['name']?.toString() ?? '',
    );

    final usernameController = TextEditingController(
      text: getUsername(
        profileData,
        profileData['name']?.toString() ?? '',
      ),
    );

    final rollNoController = TextEditingController(
      text: profileData['rollNo']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.edit_outlined,
                color: primaryGreen,
              ),
              SizedBox(width: 10),
              Text(
                'Edit Profile',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: const Icon(
                        Icons.person_outline,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return 'Enter your full name';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  TextFormField(
                    controller: usernameController,
                    decoration: InputDecoration(
                      labelText: 'Username',
                      prefixIcon: const Icon(
                        Icons.alternate_email,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return 'Enter a username';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  TextFormField(
                    controller: rollNoController,
                    decoration: InputDecoration(
                      labelText: 'Roll No.',
                      prefixIcon: const Icon(
                        Icons.badge_outlined,
                      ),
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  TextFormField(
                    initialValue: user.email ?? '',
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      prefixIcon: const Icon(
                        Icons.email_outlined,
                      ),
                      helperText:
                          'Email is linked to your login account.',
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                try {
                  await _firestore
                      .collection('users')
                      .doc(user.uid)
                      .set({
                    'name': nameController.text.trim(),
                    'username':
                        usernameController.text.trim(),
                    'rollNo':
                        rollNoController.text.trim(),
                  }, SetOptions(merge: true));

                  if (!mounted) return;

                  Navigator.pop(dialogContext);

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Profile updated successfully.',
                      ),
                    ),
                  );
                } catch (e) {
                  if (!mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Error updating profile: $e',
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(10),
                ),
              ),
              child: const Text('Save Changes'),
            ),
          ],
        );
      },
    );

    nameController.dispose();
    usernameController.dispose();
    rollNoController.dispose();
  }

  // =========================================================
  // PERSONAL INFORMATION
  // =========================================================

  void openPersonalInformation(
    Map<String, dynamic> profileData,
  ) {
    final user = _auth.currentUser;

    if (user == null) return;

    final String name =
        profileData['name']?.toString() ?? 'User';

    final String username =
        getUsername(profileData, name);

    final String email =
        profileData['email']?.toString() ??
            user.email ??
            '';

    final String rollNo =
        profileData['rollNo']?.toString() ?? 'N/A';

    final String? profileImage =
        profileData['profileImage']?.toString();

    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: backgroundColor,
          appBar: AppBar(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            elevation: 0,
            title: const Text(
              'Personal Information',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Edit Profile',
                onPressed: () {
                  showEditProfileDialog(profileData);
                },
                icon: const Icon(
                  Icons.edit_outlined,
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 15),

                CircleAvatar(
                  radius: 55,
                  backgroundColor:
                      primaryGreen.withOpacity(0.10),
                  backgroundImage:
                      profileImage != null &&
                              profileImage.isNotEmpty
                          ? NetworkImage(profileImage)
                          : null,
                  child:
                      profileImage == null ||
                              profileImage.isEmpty
                          ? const Icon(
                              Icons.person,
                              size: 58,
                              color: primaryGreen,
                            )
                          : null,
                ),

                const SizedBox(height: 14),

                Text(
                  username,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.mainText,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.secondaryText,
                  ),
                ),

                const SizedBox(height: 28),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.inputBackground,
                    borderRadius:
                        BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withOpacity(0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Account Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.mainText,
                        ),
                      ),

                      const SizedBox(height: 20),

                      _buildInformationRow(
                        icon: Icons.person_outline,
                        title: 'Full Name',
                        value: name,
                      ),

                      const Divider(height: 28),

                      _buildInformationRow(
                        icon: Icons.alternate_email,
                        title: 'Username',
                        value: username,
                      ),

                      const Divider(height: 28),

                      _buildInformationRow(
                        icon: Icons.email_outlined,
                        title: 'Email',
                        value: email,
                      ),

                      const Divider(height: 28),

                      _buildInformationRow(
                        icon: Icons.badge_outlined,
                        title: 'Roll No.',
                        value: rollNo,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      showEditProfileDialog(
                        profileData,
                      );
                    },
                    icon: const Icon(
                      Icons.edit_outlined,
                    ),
                    label: const Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================
  // INFORMATION ROW
  // =========================================================

  Widget _buildInformationRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color:
                primaryGreen.withOpacity(0.10),
            borderRadius:
                BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: primaryGreen,
            size: 21,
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
                  fontSize: 12,
                  color:
                      AppColors.secondaryText,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                value.isEmpty ? 'N/A' : value,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w600,
                  color:
                      AppColors.mainText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================
  // PRIVACY DIALOG
  // =========================================================

  Future<void> _showPrivacyDialog(
    BuildContext sheetContext,
    StateSetter setSheetState,
  ) async {
    String tempValue = _privacyMode;

    final selected = await showDialog<String>(
      context: sheetContext,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: primaryGreen,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Privacy',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    value: 'Everyone',
                    groupValue: tempValue,
                    activeColor:
                        primaryGreen,
                    title:
                        const Text('Everyone'),
                    subtitle:
                        const Text(
                      'Your journals can be viewed by everyone.',
                      style: TextStyle(
                        fontSize: 12,
                      ),
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        tempValue = value;
                      });
                    },
                  ),

                  RadioListTile<String>(
                    value: 'Only Me',
                    groupValue: tempValue,
                    activeColor:
                        primaryGreen,
                    title:
                        const Text('Only Me'),
                    subtitle:
                        const Text(
                      'Keep your journals private.',
                      style: TextStyle(
                        fontSize: 12,
                      ),
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        tempValue = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      tempValue,
                    );
                  },
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        primaryGreen,
                    foregroundColor:
                        Colors.white,
                  ),
                  child:
                      const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected != null) {
      await _setPrivacy(selected);

      if (!mounted) return;

      setSheetState(() {});
    }
  }

  // =========================================================
  // APPEARANCE DIALOG
  // =========================================================

  Future<void> _showAppearanceDialog(
    BuildContext sheetContext,
    StateSetter setSheetState,
  ) async {
    String tempValue = _appearanceMode;

    final selected = await showDialog<String>(
      context: sheetContext,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.palette_outlined,
                    color: primaryGreen,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Appearance',
                    style: TextStyle(
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize:
                    MainAxisSize.min,
                children: [
                  RadioListTile<String>(
                    value: 'Light',
                    groupValue: tempValue,
                    activeColor:
                        primaryGreen,
                    title: const Row(
                      children: [
                        Icon(
                          Icons
                              .light_mode_outlined,
                          color:
                              primaryGreen,
                        ),
                        SizedBox(width: 12),
                        Text('Light'),
                      ],
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        tempValue = value;
                      });
                    },
                  ),

                  RadioListTile<String>(
                    value: 'Dark',
                    groupValue: tempValue,
                    activeColor:
                        primaryGreen,
                    title: const Row(
                      children: [
                        Icon(
                          Icons
                              .dark_mode_outlined,
                          color:
                              primaryGreen,
                        ),
                        SizedBox(width: 12),
                        Text('Dark'),
                      ],
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        tempValue = value;
                      });
                    },
                  ),

                  RadioListTile<String>(
                    value: 'System',
                    groupValue: tempValue,
                    activeColor:
                        primaryGreen,
                    title: const Row(
                      children: [
                        Icon(
                          Icons
                              .settings_suggest_outlined,
                          color:
                              primaryGreen,
                        ),
                        SizedBox(width: 12),
                        Text('System'),
                      ],
                    ),
                    onChanged: (value) {
                      if (value == null) {
                        return;
                      }

                      setDialogState(() {
                        tempValue = value;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                    );
                  },
                  child:
                      const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(
                      dialogContext,
                      tempValue,
                    );
                  },
                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        primaryGreen,
                    foregroundColor:
                        Colors.white,
                  ),
                  child:
                      const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected != null) {
      await _setAppearance(selected);

      if (!mounted) return;

      setSheetState(() {});
    }
  }

  // =========================================================
  // SETTINGS
  // =========================================================

  void openSettings() {
    Navigator.pop(context);

    showModalBottomSheet(
      context: context,
      backgroundColor:
          AppColors.inputBackground,
      isScrollControlled: true,
      shape:
          const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (
            context,
            setSheetState,
          ) {
            return SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  25,
                ),
                child: Column(
                  mainAxisSize:
                      MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration:
                          BoxDecoration(
                        color:
                            AppColors.border,
                        borderRadius:
                            BorderRadius.circular(
                          10,
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Align(
                      alignment:
                          Alignment.centerLeft,
                      child: Text(
                        'Settings',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              AppColors.mainText,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      decoration:
                          BoxDecoration(
                        color:
                            AppColors.background,
                        borderRadius:
                            BorderRadius.circular(
                          15,
                        ),
                      ),
                      child:
                          SwitchListTile(
                        value:
                            _notificationsEnabled,
                        activeColor:
                            primaryGreen,
                        secondary:
                            Container(
                          padding:
                              const EdgeInsets
                                  .all(9),
                          decoration:
                              BoxDecoration(
                            color:
                                primaryGreen
                                    .withOpacity(
                                      0.10,
                                    ),
                            borderRadius:
                                BorderRadius
                                    .circular(
                              10,
                            ),
                          ),
                          child:
                              const Icon(
                            Icons
                                .notifications_none,
                            color:
                                primaryGreen,
                          ),
                        ),
                        title:
                            const Text(
                          'Notifications',
                          style: TextStyle(
                            fontWeight:
                                FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          _notificationsEnabled
                              ? 'Notifications are enabled'
                              : 'Notifications are disabled',
                          style:
                              const TextStyle(
                            fontSize: 12,
                          ),
                        ),
                        onChanged:
                            (value) async {
                          await _setNotifications(
                            value,
                          );

                          if (!mounted) {
                            return;
                          }

                          setSheetState(
                            () {},
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 10),

                    ListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 10,
                      ),
                      leading:
                          Container(
                        padding:
                            const EdgeInsets
                                .all(9),
                        decoration:
                            BoxDecoration(
                          color:
                              primaryGreen
                                  .withOpacity(
                                    0.10,
                                  ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            10,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons.lock_outline,
                          color:
                              primaryGreen,
                        ),
                      ),
                      title:
                          const Text(
                        'Privacy',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Who can see your journals: $_privacyMode',
                        style:
                            const TextStyle(
                          fontSize: 12,
                        ),
                      ),
                      trailing:
                          const Icon(
                        Icons.chevron_right,
                        color: Colors.grey,
                      ),
                      onTap: () {
                        _showPrivacyDialog(
                          sheetContext,
                          setSheetState,
                        );
                      },
                    ),

                    const SizedBox(height: 5),

                    ListTile(
                      contentPadding:
                          const EdgeInsets
                              .symmetric(
                        horizontal: 10,
                      ),
                      leading:
                          Container(
                        padding:
                            const EdgeInsets
                                .all(9),
                        decoration:
                            BoxDecoration(
                          color:
                              primaryGreen
                                  .withOpacity(
                                    0.10,
                                  ),
                          borderRadius:
                              BorderRadius
                                  .circular(
                            10,
                          ),
                        ),
                        child:
                            const Icon(
                          Icons
                              .palette_outlined,
                          color:
                              primaryGreen,
                        ),
                      ),
                      title:
                          const Text(
                        'Appearance',
                        style: TextStyle(
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        'Current: $_appearanceMode',
                        style:
                            const TextStyle(
                          fontSize: 12,
                        ),
                      ),
                      trailing:
                          const Icon(
                        Icons.chevron_right,
                        color: Colors.grey,
                      ),
                      onTap: () {
                        _showAppearanceDialog(
                          sheetContext,
                          setSheetState,
                        );
                      },
                    ),

                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // =========================================================
  // PROFILE DRAWER
  // =========================================================

  Widget buildProfileDrawer(
    BuildContext context,
    Map<String, dynamic> profileData,
  ) {
    final user = _auth.currentUser;

    final String name =
        profileData['name']?.toString() ?? 'User';

    final String username =
        getUsername(profileData, name);

    final String email =
        profileData['email']?.toString() ??
            user?.email ??
            '';

    final String? profileImage =
        profileData['profileImage']?.toString();

    return Drawer(
      backgroundColor: backgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.fromLTRB(
                22,
                25,
                22,
                25,
              ),
              decoration:
                  const BoxDecoration(
                color: primaryGreen,
                borderRadius:
                    BorderRadius.only(
                  bottomLeft:
                      Radius.circular(25),
                  bottomRight:
                      Radius.circular(25),
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 38,
                        backgroundColor:
                            Colors.white
                                .withOpacity(0.15),
                        backgroundImage:
                            profileImage != null &&
                                    profileImage.isNotEmpty
                                ? NetworkImage(
                                    profileImage,
                                  )
                                : null,
                        child:
                            profileImage ==
                                        null ||
                                    profileImage.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 40,
                                    color:
                                        Colors.white,
                                  )
                                : null,
                      ),

                      const SizedBox(width: 15),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Text(
                              username,
                              maxLines: 1,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                              style:
                                  const TextStyle(
                                color:
                                    Colors.white,
                                fontSize: 19,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),

                            const SizedBox(
                              height: 6,
                            ),

                            Text(
                              email,
                              maxLines: 2,
                              overflow:
                                  TextOverflow
                                      .ellipsis,
                              style: TextStyle(
                                color:
                                    AppColors
                                        .softAccent,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            const Padding(
              padding:
                  EdgeInsets.fromLTRB(
                20,
                8,
                20,
                4,
              ),
              child: Align(
                alignment:
                    Alignment.centerLeft,
                child: Text(
                  'Account',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ),

            // =================================================
            // PERSONAL INFORMATION
            // =================================================

            ListTile(
              leading: _drawerIcon(
                Icons.person_outline,
              ),
              title: const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Name, email and roll no.',
                style: TextStyle(
                  fontSize: 12,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: Colors.grey,
              ),
              onTap: () {
                openPersonalInformation(
                  profileData,
                );
              },
            ),

            // =================================================
            // EDIT PROFILE
            // =================================================

            ListTile(
              leading: _drawerIcon(
                Icons.edit_outlined,
              ),
              title: const Text(
                'Edit Profile',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Update your profile',
                style: TextStyle(
                  fontSize: 12,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: Colors.grey,
              ),
              onTap: () {
                Navigator.pop(context);

                showEditProfileDialog(
                  profileData,
                );
              },
            ),

            const SizedBox(height: 5),

            const Padding(
              padding:
                  EdgeInsets.fromLTRB(
                20,
                8,
                20,
                4,
              ),
              child: Align(
                alignment:
                    Alignment.centerLeft,
                child: Text(
                  'Social',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ),

            // =================================================
            // NOTIFICATIONS
            // =================================================

            StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
                  unreadNotificationsStream(),
              builder:
                  (context, snapshot) {
                final int count =
                    snapshot.data?.docs.length ?? 0;

                return ListTile(
                  leading: _drawerIcon(
                    Icons.notifications_none_rounded,
                  ),
                  title: const Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Likes, comments and requests',
                    style: TextStyle(
                      fontSize: 12,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      if (count > 0)
                        Container(
                          constraints:
                              const BoxConstraints(
                            minWidth: 22,
                          ),
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors.red,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                          ),
                          child:
                              Text(
                            count > 99
                                ? '99+'
                                : count.toString(),
                            textAlign:
                                TextAlign.center,
                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize: 10,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                  onTap: openNotifications,
                );
              },
            ),

            // =================================================
            // FOLLOW REQUESTS
            // =================================================

            StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
                  followRequestsStream(),
              builder:
                  (context, snapshot) {
                final int count =
                    snapshot.data?.docs.length ?? 0;

                return ListTile(
                  leading: _drawerIcon(
                    Icons.person_add_alt_1_outlined,
                  ),
                  title: const Text(
                    'Follow Requests',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'People who want to follow you',
                    style: TextStyle(
                      fontSize: 12,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      if (count > 0)
                        Container(
                          constraints:
                              const BoxConstraints(
                            minWidth: 22,
                          ),
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors.red,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                          ),
                          child:
                              Text(
                            count > 99
                                ? '99+'
                                : count.toString(),
                            textAlign:
                                TextAlign.center,
                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize: 10,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                  onTap: openFollowRequests,
                );
              },
            ),

            // =================================================
            // MESSAGES
            // =================================================

            StreamBuilder<int>(
              stream: unreadMessagesStream(),
              builder: (context, snapshot) {
                final int count = snapshot.data ?? 0;

                return ListTile(
                  leading: _drawerIcon(
                    Icons.chat_bubble_outline_rounded,
                  ),
                  title: const Text(
                    'Messages',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: const Text(
                    'Chat with other users',
                    style: TextStyle(
                      fontSize: 12,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (count > 0)
                        Container(
                          constraints:
                              const BoxConstraints(
                            minWidth: 22,
                          ),
                          padding:
                              const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius:
                                BorderRadius.circular(20),
                          ),
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.pop(context);

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const MessagesPage(),
                      ),
                    );
                  },
                );
              },
            ),

            // =================================================
            // COLLABORATION REQUESTS
            // =================================================

            StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream:
                  collaborationRequestsStream(),
              builder:
                  (context, snapshot) {
                final int count =
                    snapshot.data?.docs.length ?? 0;

                return ListTile(
                  leading: _drawerIcon(
                    Icons.group_outlined,
                  ),
                  title:
                      const Text(
                    'Collaboration Requests',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          FontWeight.w600,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize:
                        MainAxisSize.min,
                    children: [
                      if (count > 0)
                        Container(
                          padding:
                              const EdgeInsets
                                  .symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration:
                              BoxDecoration(
                            color: Colors.red,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                          ),
                          child:
                              Text(
                            count.toString(),
                            style:
                                const TextStyle(
                              color:
                                  Colors.white,
                              fontSize: 11,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),
                        ),
                      const SizedBox(
                        width: 5,
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color:
                            Colors.grey,
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.pop(context);

                    openCollaborationRequests();
                  },
                );
              },
            ),

            // =================================================
            // SETTINGS
            // =================================================

            ListTile(
              leading: _drawerIcon(
                Icons.settings_outlined,
              ),
              title: const Text(
                'Settings',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'App preferences',
                style: TextStyle(
                  fontSize: 12,
                ),
              ),
              trailing: const Icon(
                Icons.chevron_right,
                color: Colors.grey,
              ),
              onTap: openSettings,
            ),

            const Spacer(),

            Padding(
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Divider(
                color: Colors.grey.shade300,
              ),
            ),

            Padding(
              padding:
                  const EdgeInsets.fromLTRB(
                10,
                4,
                10,
                15,
              ),
              child: ListTile(
                leading: Container(
                  padding:
                      const EdgeInsets.all(9),
                  decoration:
                      BoxDecoration(
                    color: Colors.red
                        .withOpacity(0.08),
                    borderRadius:
                        BorderRadius.circular(
                      10,
                    ),
                  ),
                  child: const Icon(
                    Icons.logout,
                    color: Colors.red,
                  ),
                ),
                title: const Text(
                  'Sign Out',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);

                  signOut();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================================================
  // DRAWER ICON
  // =========================================================

  Widget _drawerIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color:
            primaryGreen.withOpacity(0.10),
        borderRadius:
            BorderRadius.circular(10),
      ),
      child: Icon(
        icon,
        color: primaryGreen,
        size: 21,
      ),
    );
  }

  // =========================================================
  // JOURNAL CARD
  // =========================================================

  Widget buildJournalCard(
    String journalId,
    Map<String, dynamic> journal,
  ) {
    final user = _auth.currentUser;

    final String title =
        journal['title']?.toString() ??
            'Untitled Journal';

    final String displayDescription =
        getDisplayDescription(
      journal['description'],
    );

    final String originalDescription =
        journal['description']?.toString() ??
            '';

    final String date =
        formatJournalDate(journal['date']);

    final String ownerId =
        journal['userId']
                ?.toString()
                .trim() ??
            '';

    final bool isOwner =
        user != null && ownerId == user.uid;

    final dynamic collaboratorsData =
        journal['collaborators'];

    final List<String> collaborators =
        collaboratorsData is List
            ? collaboratorsData
                .map(
                  (id) =>
                      id.toString().trim(),
                )
                .where(
                  (id) =>
                      id.isNotEmpty,
                )
                .toSet()
                .toList()
            : <String>[];

    final bool isCollaborator =
        user != null &&
        collaborators.contains(user.uid);

    final bool canEdit =
        isOwner || isCollaborator;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                JournalDetailPage(
              journalId: journalId,
              name:
                  journal['userName']
                          ?.toString() ??
                      'User',
              title: title,
              description:
                  originalDescription,
              date: date,
            ),
          ),
        );
      },
      child: Container(
        margin:
            const EdgeInsets.only(
          bottom: 14,
        ),
        padding:
            const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              AppColors.inputBackground,
          borderRadius:
              BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withOpacity(0.06),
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
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow:
                        TextOverflow
                            .ellipsis,
                    style:
                        const TextStyle(
                      fontSize: 17,
                      fontWeight:
                          FontWeight.bold,
                      color:
                          AppColors.mainText,
                    ),
                  ),
                ),

                if (canEdit)
                  PopupMenuButton<
                      String>(
                    icon: const Icon(
                      Icons.more_vert,
                      color:
                          Colors.grey,
                    ),
                    onSelected:
                        (value) {
                      if (value ==
                          'edit') {
                        editJournal(
                          journalId,
                          journal,
                        );
                      } else if (value ==
                          'delete') {
                        deleteJournal(
                          journalId,
                          journal,
                        );
                      }
                    },
                    itemBuilder:
                        (context) {
                      return [
                        const PopupMenuItem<
                            String>(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(
                                Icons
                                    .edit_outlined,
                                size: 19,
                              ),
                              SizedBox(
                                width: 10,
                              ),
                              Text(
                                'Edit Journal',
                              ),
                            ],
                          ),
                        ),

                        if (isOwner)
                          const PopupMenuItem<
                              String>(
                            value:
                                'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons
                                      .delete_outline,
                                  size: 19,
                                  color:
                                      Colors.red,
                                ),
                                SizedBox(
                                  width: 10,
                                ),
                                Text(
                                  'Delete Journal',
                                ),
                              ],
                            ),
                          ),
                      ];
                    },
                  ),
              ],
            ),

            const SizedBox(height: 8),

            if (displayDescription
                .isNotEmpty)
              Text(
                displayDescription,
                maxLines: 2,
                overflow:
                    TextOverflow.ellipsis,
                style:
                    const TextStyle(
                  fontSize: 14,
                  color:
                      AppColors
                          .secondaryText,
                  height: 1.4,
                ),
              ),

            const SizedBox(height: 12),

            Row(
              children: [
                Icon(
                  Icons
                      .calendar_today_outlined,
                  size: 14,
                  color:
                      Colors.grey.shade500,
                ),

                const SizedBox(width: 6),

                Text(
                  date,
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        Colors.grey
                            .shade500,
                  ),
                ),

                const Spacer(),

                Container(
                  padding:
                      const EdgeInsets
                          .symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration:
                      BoxDecoration(
                    color: isCollaborator
                        ? Colors.orange
                            .withOpacity(
                              0.10,
                            )
                        : Colors.green
                            .withOpacity(
                              0.10,
                            ),
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                  ),
                  child: Text(
                    isCollaborator
                        ? 'Collaborator'
                        : 'Owner',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight:
                          FontWeight.w600,
                      color: isCollaborator
                          ? Colors.orange
                              .shade700
                          : Colors.green
                              .shade700,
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

  // =========================================================
  // ADD NEW JOURNAL
  // =========================================================

  Future<void> addNewJournal() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            const AddJournalPage(),
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'No user logged in',
          ),
        ),
      );
    }

    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    final background = isDark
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
        ? AppColors.accent
        : AppColors.primary;

    return Scaffold(
      backgroundColor: background,
      drawer:
          StreamBuilder<
              DocumentSnapshot<
                  Map<String, dynamic>>>(
        stream: profileStream(),
        builder:
            (context, snapshot) {
          final profileData =
              snapshot.data?.data() ??
                  {};

          return buildProfileDrawer(
            context,
            profileData,
          );
        },
      ),
      body:
          StreamBuilder<
              DocumentSnapshot<
                  Map<String, dynamic>>>(
        stream: profileStream(),
        builder:
            (context, profileSnapshot) {
          if (profileSnapshot
                  .connectionState ==
              ConnectionState.waiting) {
            return Center(
              child:
                  CircularProgressIndicator(
                strokeWidth: 2.5,
                color: primaryColor,
              ),
            );
          }

          if (profileSnapshot
              .hasError) {
            return Center(
              child: Text(
                'Unable to load profile.',
                style: TextStyle(
                  color: textColor,
                ),
              ),
            );
          }

          final profileData =
              profileSnapshot.data
                      ?.data() ??
                  {};

          final name =
              profileData['name']
                      ?.toString() ??
                  'User';

          final username =
              getUsername(
            profileData,
            name,
          );

          final email =
              profileData['email']
                      ?.toString() ??
                  user.email ??
                  '';

          final rollNo =
              profileData['rollNo']
                      ?.toString() ??
                  '';

          final profileImage =
              profileData['profileImage']
                  ?.toString();

          return SafeArea(
            bottom: false,
            child:
                CustomScrollView(
              physics:
                  const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets
                            .fromLTRB(
                      20,
                      18,
                      20,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child:
                                  Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Text(
                                    'MY PROFILE',
                                    style:
                                        TextStyle(
                                      color:
                                          primaryColor,
                                      fontSize:
                                          10,
                                      letterSpacing:
                                          2.0,
                                      fontWeight:
                                          FontWeight
                                              .w600,
                                    ),
                                  ),

                                  const SizedBox(
                                    height: 5,
                                  ),

                                  Text(
                                    'Your writing space',
                                    style:
                                        TextStyle(
                                      color:
                                          textColor,
                                      fontSize:
                                          24,
                                      fontWeight:
                                          FontWeight
                                              .w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            Builder(
                              builder:
                                  (context) =>
                                      Material(
                                color:
                                    Colors
                                        .transparent,
                                child:
                                    InkWell(
                                  onTap: () =>
                                      Scaffold.of(
                                        context,
                                      ).openDrawer(),
                                  borderRadius:
                                      BorderRadius
                                          .circular(
                                    50,
                                  ),
                                  child:
                                      Container(
                                    height:
                                        44,
                                    width:
                                        44,
                                    decoration:
                                        BoxDecoration(
                                      color:
                                          isDark
                                              ? AppColors
                                                  .inputBackgroundDark
                                              : AppColors
                                                  .softAccent,
                                      shape:
                                          BoxShape
                                              .circle,
                                      border:
                                          Border.all(
                                        color:
                                            borderColor,
                                      ),
                                    ),
                                    child:
                                        Icon(
                                      Icons
                                          .menu_rounded,
                                      color:
                                          primaryColor,
                                      size:
                                          22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(
                          height: 18,
                        ),

                        // =================================================
                        // PROFILE CARD
                        // =================================================

                        Container(
                          width:
                              double.infinity,
                          padding:
                              const EdgeInsets
                                  .all(20),
                          decoration:
                              BoxDecoration(
                            color:
                                cardColor,
                            borderRadius:
                                BorderRadius
                                    .circular(
                              20,
                            ),
                            border:
                                Border.all(
                              color:
                                  borderColor,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors
                                    .black
                                    .withOpacity(
                                  0.035,
                                ),
                                blurRadius:
                                    14,
                                offset:
                                    const Offset(
                                  0,
                                  5,
                                ),
                              ),
                            ],
                          ),
                          child:
                              Column(
                            children: [
                              Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment
                                        .start,
                                children: [
                                  Container(
                                    width:
                                        82,
                                    height:
                                        82,
                                    decoration:
                                        BoxDecoration(
                                      shape:
                                          BoxShape
                                              .circle,
                                      color: isDark
                                          ? AppColors
                                              .primaryDark
                                              .withOpacity(
                                              0.25,
                                            )
                                          : AppColors
                                              .softAccent,
                                      border:
                                          Border.all(
                                        color:
                                            primaryColor
                                                .withOpacity(
                                          0.20,
                                        ),
                                        width:
                                            2,
                                      ),
                                    ),
                                    child:
                                        ClipOval(
                                      child:
                                          profileImage !=
                                                      null &&
                                                  profileImage
                                                      .isNotEmpty
                                              ? Image
                                                  .network(
                                                  profileImage,
                                                  fit: BoxFit
                                                      .cover,
                                                  errorBuilder:
                                                      (
                                                    _,
                                                    __,
                                                    ___,
                                                  ) =>
                                                      Icon(
                                                    Icons
                                                        .person_outline_rounded,
                                                    size:
                                                        40,
                                                    color:
                                                        primaryColor,
                                                  ),
                                                )
                                              : Icon(
                                                  Icons
                                                      .person_outline_rounded,
                                                  size:
                                                      40,
                                                  color:
                                                      primaryColor,
                                                ),
                                    ),
                                  ),

                                  const SizedBox(
                                    width: 16,
                                  ),

                                  Expanded(
                                    child:
                                        Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment
                                              .start,
                                      children: [
                                        Text(
                                          username,
                                          maxLines:
                                              1,
                                          overflow:
                                              TextOverflow
                                                  .ellipsis,
                                          style:
                                              TextStyle(
                                            color:
                                                textColor,
                                            fontSize:
                                                21,
                                            fontWeight:
                                                FontWeight
                                                    .w700,
                                          ),
                                        ),

                                        const SizedBox(
                                          height: 5,
                                        ),

                                        Text(
                                          email,
                                          maxLines:
                                              1,
                                          overflow:
                                              TextOverflow
                                                  .ellipsis,
                                          style:
                                              TextStyle(
                                            color:
                                                secondaryColor,
                                            fontSize:
                                                12.5,
                                          ),
                                        ),

                                        if (rollNo
                                            .isNotEmpty) ...[
                                          const SizedBox(
                                            height:
                                                8,
                                          ),

                                          Container(
                                            padding:
                                                const EdgeInsets
                                                    .symmetric(
                                              horizontal:
                                                  9,
                                              vertical:
                                                  5,
                                            ),
                                            decoration:
                                                BoxDecoration(
                                              color: isDark
                                                  ? AppColors
                                                      .primaryDark
                                                      .withOpacity(
                                                      0.25,
                                                    )
                                                  : AppColors
                                                      .softAccent,
                                              borderRadius:
                                                  BorderRadius
                                                      .circular(
                                                10,
                                              ),
                                            ),
                                            child:
                                                Text(
                                              'Roll No. $rollNo',
                                              style:
                                                  TextStyle(
                                                color:
                                                    primaryColor,
                                                fontSize:
                                                    11,
                                                fontWeight:
                                                    FontWeight
                                                        .w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),

                                  IconButton(
                                    onPressed:
                                        () =>
                                            showEditProfileDialog(
                                      profileData,
                                    ),
                                    icon:
                                        Icon(
                                      Icons
                                          .edit_outlined,
                                      color:
                                          secondaryColor,
                                      size:
                                          20,
                                    ),
                                    tooltip:
                                        'Edit profile',
                                  ),
                                ],
                              ),

                              const SizedBox(
                                height: 18,
                              ),

                              Divider(
                                height: 1,
                                color:
                                    borderColor,
                              ),

                              const SizedBox(
                                height: 16,
                              ),

                              Row(
                                children: [
                                  Expanded(
                                    child:
                                        _profileAction(
                                      icon: Icons
                                          .add_rounded,
                                      label:
                                          'New Journal',
                                      onTap:
                                          addNewJournal,
                                      primaryColor:
                                          primaryColor,
                                      textColor:
                                          textColor,
                                      secondaryColor:
                                          secondaryColor,
                                      cardColor:
                                          background,
                                      borderColor:
                                          borderColor,
                                    ),
                                  ),

                                  const SizedBox(
                                    width: 10,
                                  ),

                                  Expanded(
                                    child:
                                        _profileAction(
                                      icon: Icons
                                          .people_outline_rounded,
                                      label:
                                          'Requests',
                                      onTap:
                                          openCollaborationRequests,
                                      primaryColor:
                                          primaryColor,
                                      textColor:
                                          textColor,
                                      secondaryColor:
                                          secondaryColor,
                                      cardColor:
                                          background,
                                      borderColor:
                                          borderColor,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(
                          height: 16,
                        ),

                        // =================================================
                        // STATS
                        // =================================================

                        StreamBuilder<
                            QuerySnapshot<
                                Map<String,
                                    dynamic>>>(
                          stream:
                              userJournalsStream(),
                          builder:
                              (
                            context,
                            journalSnapshot,
                          ) {
                            final totalJournals =
                                journalSnapshot
                                        .data
                                        ?.docs
                                        .length ??
                                    0;

                            return StreamBuilder<
                                int>(
                              stream:
                                  receivedLikesStream(),
                              builder:
                                  (
                                context,
                                likesSnapshot,
                              ) {
                                final totalLikes =
                                    likesSnapshot
                                            .data ??
                                        0;

                                final followers =
                                    profileData[
                                            'followersCount'] ??
                                        0;

                                final following =
                                    profileData[
                                            'followingCount'] ??
                                        0;

                                return Container(
                                  padding:
                                      const EdgeInsets
                                          .symmetric(
                                    vertical:
                                        18,
                                    horizontal:
                                        4,
                                  ),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        cardColor,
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
                                  child:
                                      Row(
                                    children: [
                                      _buildStat(
                                        totalJournals
                                            .toString(),
                                        'Journals',
                                      ),

                                      _buildStat(
  followers.toString(),
  'Followers',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowersPage(
          userId: user.uid,
          userName: username,
        ),
      ),
    );
  },
),

_buildStat(
  following.toString(),
  'Following',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FollowingPage(
          userId: user.uid,
          userName: username,
        ),
      ),
    );
  },
),

                                      _buildStat(
                                        totalLikes
                                            .toString(),
                                        'Likes',
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),

                        const SizedBox(
                          height: 26,
                        ),

                        // =================================================
                        // JOURNALS HEADER
                        // =================================================

                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'My Journals',
                                style:
                                    TextStyle(
                                  fontSize:
                                      20,
                                  fontWeight:
                                      FontWeight
                                          .w700,
                                  color:
                                      textColor,
                                ),
                              ),
                            ),

                            Material(
                              color: Colors
                                  .transparent,
                              child:
                                  InkWell(
                                onTap:
                                    addNewJournal,
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  12,
                                ),
                                child:
                                    Container(
                                  padding:
                                      const EdgeInsets
                                          .all(9),
                                  decoration:
                                      BoxDecoration(
                                    color:
                                        primaryColor,
                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      12,
                                    ),
                                  ),
                                  child:
                                      const Icon(
                                    Icons
                                        .add_rounded,
                                    color:
                                        Colors.white,
                                    size: 21,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(
                          height: 14,
                        ),
                      ],
                    ),
                  ),
                ),

                // =========================================================
                // JOURNALS
                // =========================================================

                SliverPadding(
                  padding:
                      const EdgeInsets
                          .fromLTRB(
                    20,
                    0,
                    20,
                    30,
                  ),
                  sliver:
                      SliverToBoxAdapter(
                    child:
                        StreamBuilder<
                            QuerySnapshot<
                                Map<String,
                                    dynamic>>>(
                      stream:
                          userJournalsStream(),
                      builder:
                          (
                        context,
                        snapshot,
                      ) {
                        if (snapshot
                                .connectionState ==
                            ConnectionState
                                .waiting) {
                          return Padding(
                            padding:
                                const EdgeInsets
                                    .all(30),
                            child: Center(
                              child:
                                  CircularProgressIndicator(
                                strokeWidth:
                                    2.5,
                                color:
                                    primaryColor,
                              ),
                            ),
                          );
                        }

                        if (snapshot
                            .hasError) {
                          return Container(
                            width:
                                double.infinity,
                            padding:
                                const EdgeInsets
                                    .all(24),
                            decoration:
                                BoxDecoration(
                              color:
                                  cardColor,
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
                            child: Text(
                              'Unable to load journals.',
                              textAlign:
                                  TextAlign.center,
                              style:
                                  TextStyle(
                                color:
                                    secondaryColor,
                              ),
                            ),
                          );
                        }

                        final journals = [
                          ...(snapshot.data
                                  ?.docs ??
                              []),
                        ];

                        journals.sort(
                          (a, b) {
                            final aDate =
                                a.data()['date'];

                            final bDate =
                                b.data()['date'];

                            DateTime aTime =
                                DateTime(2000);

                            DateTime bTime =
                                DateTime(2000);

                            if (aDate
                                is Timestamp) {
                              aTime =
                                  aDate.toDate();
                            }

                            if (bDate
                                is Timestamp) {
                              bTime =
                                  bDate.toDate();
                            }

                            return bTime
                                .compareTo(
                              aTime,
                            );
                          },
                        );

                        if (journals.isEmpty) {
                          return Container(
                            width:
                                double.infinity,
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal:
                                  24,
                              vertical: 34,
                            ),
                            decoration:
                                BoxDecoration(
                              color:
                                  cardColor,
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
                            child:
                                Column(
                              children: [
                                Container(
                                  height:
                                      58,
                                  width:
                                      58,
                                  decoration:
                                      BoxDecoration(
                                    color: isDark
                                        ? AppColors
                                            .primaryDark
                                            .withOpacity(
                                            0.25,
                                          )
                                        : AppColors
                                            .softAccent,
                                    shape:
                                        BoxShape
                                            .circle,
                                  ),
                                  child:
                                      Icon(
                                    Icons
                                        .menu_book_outlined,
                                    size:
                                        29,
                                    color:
                                        primaryColor,
                                  ),
                                ),

                                const SizedBox(
                                  height: 14,
                                ),

                                Text(
                                  'No journals yet',
                                  style:
                                      TextStyle(
                                    fontSize:
                                        16,
                                    fontWeight:
                                        FontWeight
                                            .w700,
                                    color:
                                        textColor,
                                  ),
                                ),

                                const SizedBox(
                                  height: 5,
                                ),

                                Text(
                                  'Start writing your first journal entry.',
                                  textAlign:
                                      TextAlign.center,
                                  style:
                                      TextStyle(
                                    color:
                                        secondaryColor,
                                    fontSize:
                                        13,
                                  ),
                                ),

                                const SizedBox(
                                  height: 16,
                                ),

                                ElevatedButton
                                    .icon(
                                  onPressed:
                                      addNewJournal,
                                  icon:
                                      const Icon(
                                    Icons
                                        .edit_note_rounded,
                                    size: 18,
                                  ),
                                  label:
                                      const Text(
                                    'Write Journal',
                                  ),
                                  style:
                                      ElevatedButton
                                          .styleFrom(
                                    backgroundColor:
                                        primaryColor,
                                    foregroundColor:
                                        Colors.white,
                                    elevation:
                                        0,
                                    padding:
                                        const EdgeInsets
                                            .symmetric(
                                      horizontal:
                                          16,
                                      vertical:
                                          11,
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
                                ),
                              ],
                            ),
                          );
                        }

                        return Column(
                          children:
                              journals
                                  .map(
                            (doc) =>
                                buildJournalCard(
                              doc.id,
                              doc.data(),
                            ),
                          )
                                  .toList(),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // =========================================================
  // PROFILE ACTION
  // =========================================================

  Widget _profileAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color primaryColor,
    required Color textColor,
    required Color secondaryColor,
    required Color cardColor,
    required Color borderColor,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius:
            BorderRadius.circular(14),
        child: Container(
          padding:
              const EdgeInsets.symmetric(
            vertical: 11,
            horizontal: 8,
          ),
          decoration:
              BoxDecoration(
            color: cardColor,
            borderRadius:
                BorderRadius.circular(14),
            border:
                Border.all(
              color: borderColor,
            ),
          ),
          child: Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: primaryColor,
              ),

              const SizedBox(
                width: 7,
              ),

              Flexible(
                child: Text(
                  label,
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight:
                        FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================
  // STAT WIDGET
  // =========================================================


  Widget _buildStat(
    String value,
    String label, {
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          splashColor: primaryGreen.withOpacity(0.10),
          highlightColor: primaryGreen.withOpacity(0.05),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 8,
              horizontal: 4,
            ),
            child: Column(
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.mainText,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey.shade600,
                        fontWeight: onTap != null
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),

                    if (onTap != null) ...[
                      const SizedBox(width: 3),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 13,
                        color: Colors.grey.shade500,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



// =========================================================
// HEADER CLIPPER
// =========================================================

class HomeHeaderClipper extends CustomClipper<Path> {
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