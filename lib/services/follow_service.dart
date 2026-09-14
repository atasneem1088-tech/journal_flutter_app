import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String? get _uid => _auth.currentUser?.uid;

  // =========================================================
  // SEND FOLLOW REQUEST
  // =========================================================
  Future<void> sendFollowRequest(String targetUserId) async {
    final currentUserId = _uid;
    if (currentUserId == null || currentUserId == targetUserId) return;

    // Already following? skip
    final alreadyFollowing = await _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId)
        .get();
    if (alreadyFollowing.exists) return;

    // Existing pending request? skip
    final existing = await _firestore
        .collection('followRequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending')
        .get();
    if (existing.docs.isNotEmpty) return;

    final senderDoc =
        await _firestore.collection('users').doc(currentUserId).get();
    final senderData = senderDoc.data();
    final senderName = senderData?['name']?.toString() ?? 'User';
    final senderImage = senderData?['profileImage']?.toString();

    final requestRef = await _firestore.collection('followRequests').add({
      'senderId': currentUserId,
      'senderName': senderName,
      'senderImage': senderImage,
      'receiverId': targetUserId,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('notifications')
        .add({
      'type': 'follow_request',
      'senderId': currentUserId,
      'senderName': senderName,
      'requestId': requestRef.id,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // CANCEL A REQUEST YOU SENT (before it's accepted/declined)
  // =========================================================
  Future<void> cancelFollowRequest(String targetUserId) async {
    final currentUserId = _uid;
    if (currentUserId == null) return;

    final existing = await _firestore
        .collection('followRequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending')
        .get();

    for (final doc in existing.docs) {
      await doc.reference.delete();
    }
  }

  // =========================================================
  // UNFOLLOW
  // =========================================================
  Future<void> unfollowUser(String targetUserId) async {
    final currentUserId = _uid;
    if (currentUserId == null) return;

    final batch = _firestore.batch();

    batch.delete(_firestore
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId));
    batch.delete(_firestore
        .collection('users')
        .doc(currentUserId)
        .collection('following')
        .doc(targetUserId));

    batch.set(
      _firestore.collection('users').doc(currentUserId),
      {'followingCount': FieldValue.increment(-1)},
      SetOptions(merge: true),
    );
    batch.set(
      _firestore.collection('users').doc(targetUserId),
      {'followersCount': FieldValue.increment(-1)},
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  // =========================================================
  // STATUS CHECK (for FollowButton): none | requested | following
  // =========================================================
  Stream<String> followStatus(String targetUserId) {
    final currentUserId = _uid;
    if (currentUserId == null) return Stream.value('none');

    return _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId)
        .snapshots()
        .asyncMap((followerDoc) async {
      if (followerDoc.exists) return 'following';

      final pending = await _firestore
          .collection('followRequests')
          .where('senderId', isEqualTo: currentUserId)
          .where('receiverId', isEqualTo: targetUserId)
          .where('status', isEqualTo: 'pending')
          .get();

      return pending.docs.isNotEmpty ? 'requested' : 'none';
    });
  }
}