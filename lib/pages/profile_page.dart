import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  // ==========================================
  // GET CURRENT USER PROFILE
  // ==========================================

  Future<DocumentSnapshot<Map<String, dynamic>>> getProfile() async {
    User? user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('User is not logged in');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
  }

  // ==========================================
  // SIGN OUT CONFIRMATION
  // ==========================================

  Future<void> showSignOutDialog(BuildContext context) async {
    bool? confirm = await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: const Text(
            'Sign Out',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),

          content: const Text(
            'Are you sure you want to sign out?',
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),

          actions: [
            // CANCEL
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },

              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),

            // SIGN OUT
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },

              style: ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFFE94988),

                foregroundColor: Colors.white,

                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(10),
                ),
              ),

              child: const Text(
                'Sign Out',
              ),
            ),
          ],
        );
      },
    );

    // Agar user ne Sign Out press nahi kiya
    if (confirm != true) {
      return;
    }

    // ========================================
    // FIREBASE SIGN OUT
    // ========================================

    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    // Login page par wapas
    Navigator.pushAndRemoveUntil(
      context,

      MaterialPageRoute(
        builder: (context) => const LoginPage(),
      ),

      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6EF),

      appBar: AppBar(
        title: const Text('My Profile'),

        backgroundColor:
            const Color(0xFFF2F6EF),

        elevation: 0,
      ),

      body: FutureBuilder<
          DocumentSnapshot<Map<String, dynamic>>>(
        future: getProfile(),

        builder: (context, snapshot) {

          // ==================================
          // LOADING
          // ==================================

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF70AF61),
              ),
            );
          }

          // ==================================
          // ERROR
          // ==================================

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Something went wrong: ${snapshot.error}',

                style: const TextStyle(
                  fontSize: 16,
                ),

                textAlign: TextAlign.center,
              ),
            );
          }

          // ==================================
          // NO PROFILE
          // ==================================

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'No profile found',

                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            );
          }

          // ==================================
          // FIRESTORE DATA
          // ==================================

          Map<String, dynamic> data =
              snapshot.data!.data()!;

          String name =
              data['name'] ?? '';

          String email =
              data['email'] ?? '';

          String rollNo =
              data['rollNo'] ?? '';

          // ==================================
          // PROFILE UI
          // ==================================

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),

            child: Column(
              children: [

                // ==================================
                // PROFILE ICON
                // ==================================

                Container(
                  height: 100,
                  width: 100,

                  decoration: BoxDecoration(
                    color:
                        const Color(0xFFDDEDD5),

                    borderRadius:
                        BorderRadius.circular(50),
                  ),

                  child: const Icon(
                    Icons.person,

                    size: 55,

                    color:
                        Color(0xFF72B95F),
                  ),
                ),

                const SizedBox(height: 20),

                // ==================================
                // NAME
                // ==================================

                Text(
                  name,

                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight:
                        FontWeight.bold,

                    color:
                        Color(0xFF30352F),
                  ),
                ),

                const SizedBox(height: 30),

                // ==================================
                // NAME CARD
                // ==================================

                profileCard(
                  icon:
                      Icons.person_outline,

                  title: 'Name',

                  value: name,
                ),

                const SizedBox(height: 15),

                // ==================================
                // ROLL NO CARD
                // ==================================

                profileCard(
                  icon:
                      Icons.badge_outlined,

                  title: 'Roll No',

                  value: rollNo,
                ),

                const SizedBox(height: 15),

                // ==================================
                // EMAIL CARD
                // ==================================

                profileCard(
                  icon:
                      Icons.email_outlined,

                  title: 'Email',

                  value: email,
                ),

                const SizedBox(height: 35),

                // ==================================
                // SIGN OUT BUTTON
                // ==================================

                SizedBox(
                  width: double.infinity,
                  height: 52,

                  child: ElevatedButton.icon(
                    onPressed: () {
                      showSignOutDialog(context);
                    },

                    icon: const Icon(
                      Icons.logout,
                    ),

                    label: const Text(
                      'Sign Out',

                      style: TextStyle(
                        fontSize: 16,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    style:
                        ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFFE94988),

                      foregroundColor:
                          Colors.white,

                      elevation: 0,

                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                                15),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  // ==========================================
  // PROFILE CARD
  // ==========================================

  Widget profileCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius:
            BorderRadius.circular(20),

        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),

      child: Row(
        children: [

          Container(
            height: 48,
            width: 48,

            decoration: BoxDecoration(
              color:
                  const Color(0xFFDDEDD5),

              borderRadius:
                  BorderRadius.circular(14),
            ),

            child: Icon(
              icon,

              color:
                  const Color(0xFF70AF61),
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  title,

                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,

                  style: const TextStyle(
                    fontSize: 16,

                    fontWeight:
                        FontWeight.bold,

                    color:
                        Color(0xFF30352F),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}