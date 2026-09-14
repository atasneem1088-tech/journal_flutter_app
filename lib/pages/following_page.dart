import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/follow_service.dart';
import 'chat_page.dart';
import 'user_profile_page.dart';

class FollowingPage extends StatelessWidget {
  final String userId;
  final String userName;

  const FollowingPage({
    super.key,
    required this.userId,
    this.userName = 'Following',
  });

  @override
  Widget build(BuildContext context) {
    final followService = FollowService();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F3ED),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F3ED),
        foregroundColor: const Color(0xFF302A27),
        elevation: 0,
        centerTitle: true,
        title: Text(
          userName == 'Following' ? 'Following' : '$userName is following',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: Color(0xFF302A27),
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: followService.followingStream(userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load following list.',
                style: TextStyle(
                  color: Color(0xFF817872),
                  fontSize: 15,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF66534A),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 58,
                    color: Color(0xFFB79B84),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Not following anyone yet.',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF817872),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            itemCount: docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final followingUserId = docs[index].id;

              return _FollowingUserTile(
                userId: followingUserId,
              );
            },
          );
        },
      ),
    );
  }
}

class _FollowingUserTile extends StatelessWidget {
  final String userId;

  const _FollowingUserTile({
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  radius: 23,
                  backgroundColor: Color(0xFFE8DED3),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 14,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFFE8DED3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final data = snapshot.data?.data();

        if (data == null) {
          return const SizedBox.shrink();
        }

        final name = (data['name'] ?? 'User').toString();
        final username = (data['username'] ?? '').toString();
        final profileImage = (data['profileImage'] ?? '').toString();

        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UserProfilePage(
                    userId: userId,
                  ),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: const Color(0xFFE8DED3),
                    backgroundImage: profileImage.isNotEmpty
                        ? NetworkImage(profileImage)
                        : null,
                    child: profileImage.isEmpty
                        ? Text(
                            name.isNotEmpty
                                ? name[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              color: Color(0xFF66534A),
                              fontWeight: FontWeight.w600,
                              fontSize: 18,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF302A27),
                          ),
                        ),
                        if (username.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            '@$username',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF817872),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Message',
                    icon: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: Color(0xFF66534A),
                      size: 21,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatPage(
                            otherUserId: userId,
                            otherUserName: name,
                          ),
                        ),
                      );
                    },
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFB79B84),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}