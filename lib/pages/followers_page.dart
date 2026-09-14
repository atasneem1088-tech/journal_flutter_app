
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/follow_service.dart';
import 'chat_page.dart';
import 'user_profile_page.dart';

class FollowersPage extends StatelessWidget {
  final String userId;
  final String userName;

  const FollowersPage({
    super.key,
    required this.userId,
    this.userName = 'Followers',
  });

  @override
  Widget build(BuildContext context) {
    final followService = FollowService();

    return Scaffold(
      appBar: AppBar(
        title: Text('$userName - Followers'),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: followService.followersStream(userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load followers.',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final documents = snapshot.data?.docs ?? [];

          if (documents.isEmpty) {
            return const Center(
              child: Text(
                'No followers yet.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(
              vertical: 12,
            ),
            itemCount: documents.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              indent: 80,
            ),
            itemBuilder: (context, index) {
              final followerId = documents[index].id;

              return _UserListTile(
                userId: followerId,
                showMessageButton: true,
              );
            },
          );
        },
      ),
    );
  }
}

class _UserListTile extends StatelessWidget {
  final String userId;
  final bool showMessageButton;

  const _UserListTile({
    required this.userId,
    this.showMessageButton = false,
  });

  Future<Map<String, dynamic>?> _getUserData() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();

    return snapshot.data();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _getUserData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const ListTile(
            leading: CircleAvatar(
              child: SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
            title: Text('Loading...'),
          );
        }

        final data = snapshot.data;

        if (data == null) {
          return const SizedBox.shrink();
        }

        final name =
            data['name']?.toString() ??
            data['username']?.toString() ??
            'User';

        final username = data['username']?.toString();

        final profileImage = data['profileImage']?.toString();

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: CircleAvatar(
            radius: 25,
            backgroundImage:
                profileImage != null && profileImage.isNotEmpty
                    ? NetworkImage(profileImage)
                    : null,
            child:
                profileImage == null || profileImage.isEmpty
                    ? Text(
                        name.isNotEmpty
                            ? name[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
          ),
          title: Text(
            name,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: username != null && username.isNotEmpty
              ? Text('@$username')
              : null,
          trailing: showMessageButton
              ? IconButton(
                  tooltip: 'Message',
                  icon: const Icon(
                    Icons.chat_bubble_outline,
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
                )
              : null,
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
        );
      },
    );
  }
}

