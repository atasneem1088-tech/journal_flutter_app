import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'chat_page.dart';

class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor =
        isDark ? const Color(0xFF201C1A) : const Color(0xFFF7F3ED);
    final cardColor = isDark ? const Color(0xFF302A27) : Colors.white;
    final primaryText = isDark ? Colors.white : const Color(0xFF302A27);
    final secondaryText =
        isDark ? Colors.white60 : const Color(0xFF817872);
    final iconBackground =
        isDark ? const Color(0xFF514139) : const Color(0xFFE8DED3);
    final iconColor =
        isDark ? const Color(0xFFE8DED3) : const Color(0xFF66534A);

    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'New Message',
          style: TextStyle(
            color: primaryText,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
              style: TextStyle(color: primaryText),
              decoration: InputDecoration(
                hintText: 'Search users...',
                hintStyle: TextStyle(color: secondaryText),
                filled: true,
                fillColor: cardColor,
                prefixIcon: Icon(Icons.search, color: secondaryText),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load users.',
                      style: TextStyle(color: secondaryText),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: isDark
                          ? const Color(0xFFB79B84)
                          : const Color(0xFF66534A),
                    ),
                  );
                }

                final allUsers = snapshot.data?.docs ?? [];

                final filteredUsers = allUsers.where((doc) {
                  if (doc.id == currentUserId) return false;

                  if (_searchQuery.isEmpty) return true;

                  final data = doc.data();
                  final name =
                      (data['name'] ?? '').toString().toLowerCase();
                  final email =
                      (data['email'] ?? '').toString().toLowerCase();

                  return name.contains(_searchQuery) ||
                      email.contains(_searchQuery);
                }).toList();

                if (filteredUsers.isEmpty) {
                  return Center(
                    child: Text(
                      'No users found.',
                      style: TextStyle(color: secondaryText),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: filteredUsers.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final userDoc = filteredUsers[index];
                    final data = userDoc.data();

                    final name = (data['name'] ?? 'User').toString();
                    final profileImage =
                        data['profileImage']?.toString();

                    return Material(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatPage(
                                otherUserId: userDoc.id,
                                otherUserName: name,
                                otherUserImage: profileImage,
                              ),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              if (profileImage != null &&
                                  profileImage.trim().isNotEmpty)
                                CircleAvatar(
                                  radius: 24,
                                  backgroundImage:
                                      NetworkImage(profileImage),
                                )
                              else
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: iconBackground,
                                  child: Icon(
                                    Icons.person_outline_rounded,
                                    color: iconColor,
                                  ),
                                ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  name,
                                  style: TextStyle(
                                    color: primaryText,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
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
          ),
        ],
      ),
    );
  }
}