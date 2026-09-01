
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddProfilePage extends StatefulWidget {
  const AddProfilePage({super.key});

  @override
  State<AddProfilePage> createState() => _AddProfilePageState();
}

class _AddProfilePageState extends State<AddProfilePage> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final programController = TextEditingController();
  final rollNoController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    programController.dispose();
    rollNoController.dispose();
    super.dispose();
  }

  // =====================================================
  // SAVE PROFILE
  // =====================================================

  Future<void> saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first'),
        ),
      );
      return;
    }

    if (nameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        programController.text.trim().isEmpty ||
        rollNoController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );
      return;
    }

    try {
      // IMPORTANT:
      // Profile is saved inside users/{currentUser.uid}
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'name': nameController.text.trim(),
          'email': emailController.text.trim(),
          'program': programController.text.trim(),
          'rollNo': rollNoController.text.trim(),
          'followersCount': 0,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile saved successfully'),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    }
  }

  // =====================================================
  // INPUT DECORATION
  // =====================================================

  InputDecoration fieldDecoration({
    required String hint,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 15,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide.none,
      ),
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6EF),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F6EF),
        elevation: 0,

        title: const Text(
          'Create Profile',
          style: TextStyle(
            color: Color(0xFF30352F),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            // =================================================
            // FULL NAME
            // =================================================

            const Text(
              'Full Name',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: nameController,
              textCapitalization: TextCapitalization.words,
              decoration: fieldDecoration(
                hint: 'Enter your full name',
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // EMAIL
            // =================================================

            const Text(
              'Email',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: fieldDecoration(
                hint: 'Enter your email',
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // PROGRAM
            // =================================================

            const Text(
              'Program',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: programController,
              decoration: fieldDecoration(
                hint: 'Enter your program',
              ),
            ),

            const SizedBox(height: 20),

            // =================================================
            // ROLL NUMBER
            // =================================================

            const Text(
              'Roll No.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: rollNoController,
              keyboardType: TextInputType.number,
              decoration: fieldDecoration(
                hint: 'Enter your roll number',
              ),
            ),

            const SizedBox(height: 30),

            // =================================================
            // SAVE BUTTON
            // =================================================

            SizedBox(
              width: double.infinity,
              height: 52,

              child: ElevatedButton(
                onPressed: saveProfile,

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF176B3A),
                  foregroundColor: Colors.white,
                  elevation: 0,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),

                child: const Text(
                  'Save Profile',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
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

