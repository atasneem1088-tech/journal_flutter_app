import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'login_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ImagePicker picker = ImagePicker();

  bool isUploading = false;

  User? get currentUser =>
      FirebaseAuth.instance.currentUser;

  Future<DocumentSnapshot<Map<String, dynamic>>> getProfile() async {
    if (currentUser == null) {
      throw Exception('User is not logged in');
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser!.uid)
        .get();
  }

  // =====================================================
  // SHOW IMAGE OPTIONS
  // =====================================================

  void showImageOptions(String? currentImage) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius:
                        BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Profile Picture',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF145C32),
                  ),
                ),

                const SizedBox(height: 20),

                // CHANGE / UPLOAD
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9F4E7),
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.photo_library_outlined,
                      color: Color(0xFF176B3A),
                    ),
                  ),
                  title: Text(
                    currentImage == null
                        ? 'Upload Picture'
                        : 'Change Picture',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    pickAndUploadImage();
                  },
                ),

                // REMOVE
                if (currentImage != null &&
                    currentImage.isNotEmpty)
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE9E9),
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                      ),
                    ),
                    title: const Text(
                      'Remove Picture',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      removeProfilePicture(
                        currentImage,
                      );
                    },
                  ),

                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius:
                          BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.grey,
                    ),
                  ),
                  title: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // PICK + UPLOAD IMAGE
  // =====================================================

  Future<void> pickAndUploadImage() async {
    try {
      final XFile? pickedFile =
          await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile == null) {
        return;
      }

      if (!mounted) return;

      setState(() {
        isUploading = true;
      });

      User? user =
          FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception(
          'User is not logged in',
        );
      }

      File imageFile =
          File(pickedFile.path);

      // Firebase Storage reference
      Reference storageReference =
          FirebaseStorage.instance
              .ref()
              .child('profile_images')
              .child('${user.uid}.jpg');

      // Upload image
      await storageReference.putFile(
        imageFile,
      );

      // Get image URL
      String imageUrl =
          await storageReference.getDownloadURL();

      // Save URL in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'profileImage': imageUrl,
      });

      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile picture updated successfully',
          ),
        ),
      );

    } catch (e) {

      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Upload failed: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // REMOVE PROFILE PICTURE
  // =====================================================

  Future<void> removeProfilePicture(
    String imageUrl,
  ) async {

    try {
      User? user =
          FirebaseAuth.instance.currentUser;

      if (user == null) return;

      setState(() {
        isUploading = true;
      });

      // Remove from Storage
      try {
        Reference storageReference =
            FirebaseStorage.instance
                .ref()
                .child('profile_images')
                .child('${user.uid}.jpg');

        await storageReference.delete();
      } catch (_) {
        // Agar Storage file already nahi hai
      }

      // Remove URL from Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'profileImage': FieldValue.delete(),
      });

      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profile picture removed',
          ),
        ),
      );

    } catch (e) {

      if (!mounted) return;

      setState(() {
        isUploading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error removing picture: $e',
          ),
        ),
      );
    }
  }

  // =====================================================
  // SIGN OUT
  // =====================================================

  Future<void> showSignOutDialog(
    BuildContext context,
  ) async {

    bool? confirm =
        await showDialog<bool>(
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
            borderRadius:
                BorderRadius.circular(20),
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.grey,
                ),
              ),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    const Color(0xFF176B3A),
                foregroundColor:
                    Colors.white,
              ),

              child: const Text(
                'Sign Out',
              ),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();

    if (!context.mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) =>
            const LoginPage(),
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
      backgroundColor:
          const Color(0xFFF5F8F4),

      appBar: AppBar(
        backgroundColor:
            const Color(0xFFF5F8F4),
        elevation: 0,

        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Color(0xFF145C32),
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: FutureBuilder<
          DocumentSnapshot<
              Map<String, dynamic>>>(
        future: getProfile(),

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
                'Something went wrong:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!snapshot.hasData ||
              !snapshot.data!.exists) {

            return const Center(
              child: Text(
                'No profile found',
              ),
            );
          }

          final data =
              snapshot.data!.data()!;

          final String name =
              data['name'] ?? '';

          final String email =
              data['email'] ?? '';

          final String rollNo =
              data['rollNo'] ?? '';

          final String? profileImage =
              data['profileImage'];

          String memberSince = '';

          if (data['createdAt']
              is Timestamp) {

            final date =
                (data['createdAt']
                        as Timestamp)
                    .toDate();

            memberSince =
                '${date.day}/${date.month}/${date.year}';
          }

          return SingleChildScrollView(
            padding:
                const EdgeInsets.fromLTRB(
              20,
              10,
              20,
              30,
            ),

            child: Column(
              children: [

                // =================================================
                // PROFILE PICTURE
                // =================================================

                GestureDetector(
                  onTap: isUploading
                      ? null
                      : () {
                          showImageOptions(
                            profileImage,
                          );
                        },

                  child: Stack(
                    alignment:
                        Alignment.bottomRight,

                    children: [

                      Container(
                        height: 125,
                        width: 125,

                        decoration:
                            BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              const Color(
                            0xFFE9F4E7,
                          ),

                          border: Border.all(
                            color:
                                const Color(
                              0xFF176B3A,
                            ),
                            width: 3,
                          ),
                        ),

                        child: ClipOval(
                          child:
                              profileImage !=
                                          null &&
                                      profileImage
                                          .isNotEmpty
                                  ? Image.network(
                                      profileImage,
                                      fit: BoxFit.cover,
                                      width: 125,
                                      height: 125,
                                    )
                                  : const Icon(
                                      Icons.person,
                                      size: 70,
                                      color:
                                          Color(
                                        0xFF176B3A,
                                      ),
                                    ),
                        ),
                      ),

                      Container(
                        height: 38,
                        width: 38,

                        decoration:
                            const BoxDecoration(
                          color:
                              Color(0xFF176B3A),
                          shape: BoxShape.circle,
                        ),

                        child: isUploading
                            ? const Padding(
                                padding:
                                    EdgeInsets.all(
                                  9,
                                ),
                                child:
                                    CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color:
                                      Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt,
                                size: 19,
                                color:
                                    Colors.white,
                              ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // =================================================
                // NAME
                // =================================================

                Text(
                  name,
                  textAlign: TextAlign.center,

                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight:
                        FontWeight.bold,
                    color:
                        Color(0xFF145C32),
                  ),
                ),

                const SizedBox(height: 5),

                const Text(
                  'Tap your picture to change it',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 30),

                // =================================================
                // EMAIL
                // =================================================

                profileCard(
                  icon:
                      Icons.email_outlined,
                  title: 'Email',
                  value: email,
                ),

                const SizedBox(height: 14),

                // =================================================
                // ROLL NO
                // =================================================

                profileCard(
                  icon:
                      Icons.badge_outlined,
                  title: 'Roll No',
                  value: rollNo,
                ),

                const SizedBox(height: 14),

                // =================================================
                // MEMBER SINCE
                // =================================================

                profileCard(
                  icon:
                      Icons.calendar_month_outlined,
                  title: 'Member Since',
                  value:
                      memberSince.isEmpty
                          ? 'Not available'
                          : memberSince,
                ),

                const SizedBox(height: 35),

                // =================================================
                // SIGN OUT
                // =================================================

                SizedBox(
                  width: double.infinity,
                  height: 55,

                  child:
                      ElevatedButton.icon(
                    onPressed: () {
                      showSignOutDialog(
                        context,
                      );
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
                          const Color(
                        0xFF176B3A,
                      ),

                      foregroundColor:
                          Colors.white,

                      elevation: 0,

                      shape:
                          RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(
                          15,
                        ),
                      ),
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

  // =====================================================
  // PROFILE CARD
  // =====================================================

  Widget profileCard({
    required IconData icon,
    required String title,
    required String value,
  }) {

    return Container(
      width: double.infinity,

      padding:
          const EdgeInsets.all(17),

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius:
            BorderRadius.circular(17),

        border: Border.all(
          color:
              const Color(0xFFE1E6E1),
        ),
      ),

      child: Row(
        children: [

          Container(
            height: 45,
            width: 45,

            decoration: BoxDecoration(
              color:
                  const Color(0xFFE9F4E7),

              borderRadius:
                  BorderRadius.circular(13),
            ),

            child: Icon(
              icon,
              color:
                  const Color(0xFF176B3A),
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
                        Color(0xFF7A827C),
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.w600,
                    color:
                        Color(0xFF26332B),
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