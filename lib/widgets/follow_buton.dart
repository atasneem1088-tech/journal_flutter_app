
import 'package:flutter/material.dart';
import '../services/follow_service.dart';

class FollowButton extends StatelessWidget {
  final String targetUserId;

  FollowButton({
    super.key,
    required this.targetUserId,
  });

  final FollowService _followService = FollowService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String>(
      stream: _followService.followStatus(targetUserId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Follow error',
            style: TextStyle(
              color: Colors.red,
              fontSize: 12,
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 40,
            width: 110,
            child: ElevatedButton(
              onPressed: null,
              child: SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        final status = snapshot.data ?? 'none';

        // =====================================================
        // FOLLOWING
        // =====================================================
        if (status == 'following') {
          return OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF66534A),
              side: const BorderSide(
                color: Color(0xFF66534A),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              try {
                await _followService.unfollowUser(targetUserId);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unfollowed successfully'),
                    duration: Duration(seconds: 2),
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
            icon: const Icon(
              Icons.check,
              size: 18,
            ),
            label: const Text('Following'),
          );
        }

        // =====================================================
        // REQUESTED
        // =====================================================
        if (status == 'requested') {
          return OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.grey[700],
              side: BorderSide(
                color: Colors.grey.shade400,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              try {
                await _followService.cancelFollowRequest(targetUserId);

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Follow request cancelled'),
                    duration: Duration(seconds: 2),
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
            icon: const Icon(
              Icons.hourglass_top,
              size: 18,
            ),
            label: const Text('Requested'),
          );
        }

        // =====================================================
        // FOLLOW
        // =====================================================
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF66534A),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 10,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () async {
            try {
              await _followService.sendFollowRequest(targetUserId);

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Follow request sent'),
                  duration: Duration(seconds: 2),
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
          icon: const Icon(
            Icons.person_add_outlined,
            size: 18,
          ),
          label: const Text('Follow'),
        );
      },
    );
  }
}

