import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddJournalPage extends StatefulWidget {
  final String? oldId;

  final String? oldTitle;
  final String? oldDescription;
  final String? oldDate;

  const AddJournalPage({
    super.key,
    this.oldId,
    this.oldTitle,
    this.oldDescription,
    this.oldDate,
  });

  @override
  State<AddJournalPage> createState() => _AddJournalPageState();
}

class _AddJournalPageState extends State<AddJournalPage> {
  late TextEditingController titleController;
  late TextEditingController descriptionController;

  DateTime selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();

    titleController = TextEditingController(
      text: widget.oldTitle ?? '',
    );

    descriptionController = TextEditingController(
      text: widget.oldDescription ?? '',
    );

    // Old date
    if (widget.oldDate != null) {
      final parts = widget.oldDate!.split(' ');

      if (parts.length == 3) {
        selectedDate = DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // ==============================
  // SELECT DATE
  // ==============================

  Future<void> selectDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
    }
  }

  // ==============================
  // SAVE / UPDATE JOURNAL
  // ==============================

  Future<void> saveJournal() async {
    // Check fields
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );

      return;
    }

    // Get currently logged-in user
    User? currentUser = FirebaseAuth.instance.currentUser;

    // User login nahi hai
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first'),
        ),
      );

      return;
    }

    // Current user's UID
    String userId = currentUser.uid;

    try {
      // ==============================
      // EDIT JOURNAL
      // ==============================

      if (widget.oldId != null) {
        await FirebaseFirestore.instance
            .collection('journals')
            .doc(widget.oldId)
            .update({
          'title': titleController.text.trim(),
          'description': descriptionController.text.trim(),
          'date': Timestamp.fromDate(selectedDate),

          // User ID bhi rahegi
          'userId': userId,
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Journal updated successfully'),
          ),
        );
      }

      // ==============================
      // NEW JOURNAL
      // ==============================

      else {
        await FirebaseFirestore.instance
            .collection('journals')
            .add({
          'title': titleController.text.trim(),

          'description': descriptionController.text.trim(),

          'date': Timestamp.fromDate(selectedDate),

          // ⭐ VERY IMPORTANT
          // Current logged-in user's UID
          'userId': userId,

          // Journal creation time
          'createdAt': FieldValue.serverTimestamp(),
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Journal saved successfully'),
          ),
        );
      }

      // Previous page par wapas
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    }
  }

  // ==============================
  // BUILD
  // ==============================

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.oldId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F6EF),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF2F6EF),
        elevation: 0,

        title: Text(
          isEditing ? 'Edit Journal' : 'New Journal',
          style: const TextStyle(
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
            // ==============================
            // TITLE
            // ==============================

            const Text(
              'Title',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: titleController,

              decoration: InputDecoration(
                hintText: 'Enter journal title',
                filled: true,
                fillColor: Colors.white,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ==============================
            // DATE
            // ==============================

            const Text(
              'Date',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            GestureDetector(
              onTap: selectDate,

              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),

                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                ),

                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: Color(0xFF72B95F),
                    ),

                    const SizedBox(width: 12),

                    Text(
                      '${selectedDate.day} '
                      '${selectedDate.month} '
                      '${selectedDate.year}',

                      style: const TextStyle(
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // ==============================
            // DESCRIPTION
            // ==============================

            const Text(
              'Your Journal',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            TextField(
              controller: descriptionController,
              maxLines: 8,

              decoration: InputDecoration(
                hintText: 'Write your thoughts here...',
                filled: true,
                fillColor: Colors.white,

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // ==============================
            // SAVE BUTTON
            // ==============================

            SizedBox(
              width: double.infinity,
              height: 52,

              child: ElevatedButton(
                onPressed: saveJournal,

                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE94988),
                  foregroundColor: Colors.white,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),

                child: Text(
                  isEditing
                      ? 'Update Journal'
                      : 'Save Journal',

                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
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