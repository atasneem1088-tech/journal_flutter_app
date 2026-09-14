
import 'package:flutter/material.dart';
import '../services/follow_service.dart';

class FollowButton extends StatelessWidget {
  final String targetUserId;
  final FollowService _followService = FollowService();

  FollowButton({
    super.key,
    required this.targetUserId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: _followService.followStatus(targetUserId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Follow error',
            style: TextStyle(color: Colors.red),
          );
        }

        final status = snapshot.data ?? 'none';

        if (status == 'following') {
          return ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              try {
                await _followService.unfollowUser(targetUserId);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unfollowed successfully'),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Unable to unfollow: $e'),
                  ),
                );
              }
            },
            child: const Text('Following'),
          );
        }

        if (status == 'requested') {
          return ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[200],
              foregroundColor: Colors.grey[700],
            ),
            onPressed: () async {
              try {
                await _followService.cancelFollowRequest(targetUserId);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Follow request cancelled'),
                  ),
                );
              } catch (e) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Unable to cancel request: $e'),
                  ),
                );
              }
            },
            child: const Text('Requested'),
          );
        }

        return ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
          onPressed: () async {
            try {
              await _followService.sendFollowRequest(targetUserId);

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Follow request sent'),
                ),
              );
            } catch (e) {
              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Unable to follow: $e'),
                ),
              );
            }
          },
          child: const Text('Follow'),
        );
      },
    );
  }
}

