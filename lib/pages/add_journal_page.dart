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
  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    titleController = TextEditingController(
      text: widget.oldTitle ?? '',
    );

    descriptionController = TextEditingController(
      text: widget.oldDescription ?? '',
    );

    if (widget.oldDate != null) {
      final parts = widget.oldDate!.split(' ');

      if (parts.length == 3) {
        try {
          selectedDate = DateTime(
            int.parse(parts[2]),
            int.parse(parts[1]),
            int.parse(parts[0]),
          );
        } catch (_) {}
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // =====================================================
  // SELECT DATE
  // =====================================================

  Future<void> selectDate() async {
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF176B3A),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Color(0xFF26352C),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null) {
      setState(() {
        selectedDate = pickedDate;
      });
    }
  }

  // =====================================================
  // SAVE / UPDATE JOURNAL
  // =====================================================

  Future<void> saveJournal() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields'),
        ),
      );
      return;
    }

    User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    String userId = currentUser.uid;

    try {
      // =================================================
      // UPDATE EXISTING JOURNAL
      // =================================================

      if (widget.oldId != null) {
        await FirebaseFirestore.instance
            .collection('journals')
            .doc(widget.oldId)
            .update({
          'title': titleController.text.trim(),
          'description': descriptionController.text.trim(),
          'date': Timestamp.fromDate(selectedDate),
          'userId': userId,
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Journal updated successfully',
            ),
          ),
        );
      }

      // =================================================
      // CREATE NEW JOURNAL
      // =================================================

      else {
        await FirebaseFirestore.instance
            .collection('journals')
            .add({
          'title': titleController.text.trim(),
          'description': descriptionController.text.trim(),
          'date': Timestamp.fromDate(selectedDate),
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Journal saved successfully',
            ),
          ),
        );
      }

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // =====================================================
  // INPUT FIELD
  // =====================================================

  Widget journalInput({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF26352C),
          ),
        ),

        const SizedBox(height: 8),

        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFE2E9E2),
            ),
          ),

          child: TextField(
            controller: controller,
            maxLines: maxLines,

            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF26352C),
            ),

            decoration: InputDecoration(
              hintText: hint,

              hintStyle: const TextStyle(
                color: Color(0xFF9AA39D),
                fontSize: 14,
              ),

              prefixIcon: Padding(
                padding: EdgeInsets.only(
                  bottom: maxLines > 1 ? 75 : 0,
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF176B3A),
                  size: 21,
                ),
              ),

              border: InputBorder.none,

              contentPadding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================
  // BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.oldId != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F4),

      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F8F4),
        elevation: 0,

        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },

          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Color(0xFF26352C),
            size: 20,
          ),
        ),

        title: Text(
          isEditing ? 'Edit Journal' : 'New Journal',
          style: const TextStyle(
            color: Color(0xFF26352C),
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            20,
            10,
            20,
            30,
          ),

          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              // =================================================
              // TOP JOURNAL BANNER
              // =================================================

              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  color: const Color(0xFF176B3A),
                  borderRadius:
                      BorderRadius.circular(22),
                ),

                child: Row(
                  children: [
                    Container(
                      height: 52,
                      width: 52,

                      decoration: BoxDecoration(
                        color: Colors.white
                            .withOpacity(0.15),
                        borderRadius:
                            BorderRadius.circular(16),
                      ),

                      child: const Icon(
                        Icons.auto_stories_outlined,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Text(
                            isEditing
                                ? 'Update your thoughts'
                                : 'Write your thoughts',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 5),

                          const Text(
                            'Take a moment to write about your day.',
                            style: TextStyle(
                              color: Color(0xFFDCEDE2),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // =================================================
              // TITLE
              // =================================================

              journalInput(
                label: 'Journal Title',
                hint: 'Give your journal a title',
                icon: Icons.title_outlined,
                controller: titleController,
              ),

              const SizedBox(height: 20),

              // =================================================
              // DATE
              // =================================================

              const Text(
                'Date',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF26352C),
                ),
              ),

              const SizedBox(height: 8),

              GestureDetector(
                onTap: selectDate,

                child: Container(
                  width: double.infinity,

                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),

                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE2E9E2),
                    ),
                  ),

                  child: Row(
                    children: [
                      Container(
                        height: 40,
                        width: 40,

                        decoration: BoxDecoration(
                          color:
                              const Color(0xFFE8F3E9),
                          borderRadius:
                              BorderRadius.circular(12),
                        ),

                        child: const Icon(
                          Icons.calendar_today_outlined,
                          color:
                              Color(0xFF176B3A),
                          size: 20,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            const Text(
                              'Selected Date',
                              style: TextStyle(
                                fontSize: 11,
                                color:
                                    Color(0xFF8A938C),
                              ),
                            ),

                            const SizedBox(height: 3),

                            Text(
                              '${selectedDate.day} '
                              '${selectedDate.month} '
                              '${selectedDate.year}',

                              style:
                                  const TextStyle(
                                fontSize: 15,
                                fontWeight:
                                    FontWeight.w600,
                                color:
                                    Color(0xFF26352C),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const Icon(
                        Icons.keyboard_arrow_down,
                        color: Color(0xFF176B3A),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // =================================================
              // DESCRIPTION
              // =================================================

              journalInput(
                label: 'Your Journal',
                hint: 'Write your thoughts here...',
                icon: Icons.edit_note_outlined,
                controller: descriptionController,
                maxLines: 9,
              ),

              const SizedBox(height: 25),

              // =================================================
              // SAVE BUTTON
              // =================================================

              SizedBox(
                width: double.infinity,
                height: 55,

                child: ElevatedButton(
                  onPressed:
                      isSaving ? null : saveJournal,

                  style:
                      ElevatedButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF176B3A),

                    disabledBackgroundColor:
                        const Color(0xFF9AB7A4),

                    foregroundColor: Colors.white,

                    elevation: 0,

                    shape:
                        RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(16),
                    ),
                  ),

                  child: isSaving
                      ? const SizedBox(
                          height: 23,
                          width: 23,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment:
                              MainAxisAlignment.center,

                          children: [
                            Icon(
                              isEditing
                                  ? Icons.check_circle_outline
                                  : Icons.save_outlined,
                              size: 21,
                            ),

                            const SizedBox(width: 9),

                            Text(
                              isEditing
                                  ? 'Update Journal'
                                  : 'Save Journal',

                              style:
                                  const TextStyle(
                                fontSize: 16,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),

              const SizedBox(height: 12),

              // =================================================
              // CANCEL
              // =================================================

              SizedBox(
                width: double.infinity,
                height: 48,

                child: TextButton(
                  onPressed: isSaving
                      ? null
                      : () {
                          Navigator.pop(context);
                        },

                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Color(0xFF6F7972),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}