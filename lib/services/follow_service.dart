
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

    // Check if already following
    final alreadyFollowing = await _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId)
        .get();

    if (alreadyFollowing.exists) return;

    // Check if a pending request already exists
    final existingRequest = await _firestore
        .collection('followRequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();

    if (existingRequest.docs.isNotEmpty) return;

    // Get sender information
    final senderDoc =
        await _firestore.collection('users').doc(currentUserId).get();

    final senderData = senderDoc.data();

    final senderName =
        senderData?['name']?.toString() ??
        senderData?['username']?.toString() ??
        'User';

    final senderImage = senderData?['profileImage']?.toString();

    // Create follow request
    final requestRef =
        await _firestore.collection('followRequests').add({
      'senderId': currentUserId,
      'senderName': senderName,
      'senderImage': senderImage,
      'receiverId': targetUserId,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Create notification for receiver
    await _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('notifications')
        .add({
      'type': 'follow_request',
      'senderId': currentUserId,
      'senderName': senderName,
      'senderImage': senderImage,
      'requestId': requestRef.id,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // CANCEL FOLLOW REQUEST
  // =========================================================
  Future<void> cancelFollowRequest(String targetUserId) async {
    final currentUserId = _uid;

    if (currentUserId == null) return;

    final requests = await _firestore
        .collection('followRequests')
        .where('senderId', isEqualTo: currentUserId)
        .where('receiverId', isEqualTo: targetUserId)
        .where('status', isEqualTo: 'pending')
        .get();

    final batch = _firestore.batch();

    for (final doc in requests.docs) {
      batch.update(doc.reference, {
        'status': 'cancelled',
      });
    }

    await batch.commit();
  }

  // =========================================================
  // ACCEPT FOLLOW REQUEST
  // =========================================================
  Future<void> acceptFollowRequest(String requestId) async {
    final currentUserId = _uid;

    if (currentUserId == null) return;

    final requestRef =
        _firestore.collection('followRequests').doc(requestId);

    final requestSnapshot = await requestRef.get();

    if (!requestSnapshot.exists) return;

    final data = requestSnapshot.data();

    if (data == null) return;

    final senderId = data['senderId']?.toString();
    final receiverId = data['receiverId']?.toString();

    // Only receiver can accept the request
    if (receiverId != currentUserId) return;

    if (senderId == null || senderId == currentUserId) return;

    // Already following? Just mark request accepted.
    final existingFollower = await _firestore
        .collection('users')
        .doc(receiverId)
        .collection('followers')
        .doc(senderId)
        .get();

    if (existingFollower.exists) {
      await requestRef.update({
        'status': 'accepted',
      });
      return;
    }

    final batch = _firestore.batch();

    // Add sender to receiver's followers
    batch.set(
      _firestore
          .collection('users')
          .doc(receiverId)
          .collection('followers')
          .doc(senderId),
      {
        'userId': senderId,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );

    // Add receiver to sender's following
    batch.set(
      _firestore
          .collection('users')
          .doc(senderId)
          .collection('following')
          .doc(receiverId),
      {
        'userId': receiverId,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );

    // Update request status
    batch.update(requestRef, {
      'status': 'accepted',
      'acceptedAt': FieldValue.serverTimestamp(),
    });

    // Update counts
    batch.set(
      _firestore.collection('users').doc(senderId),
      {
        'followingCount': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    batch.set(
      _firestore.collection('users').doc(receiverId),
      {
        'followersCount': FieldValue.increment(1),
      },
      SetOptions(merge: true),
    );

    await batch.commit();

    // Notify sender that request was accepted
    final receiverDoc =
        await _firestore.collection('users').doc(receiverId).get();

    final receiverData = receiverDoc.data();

    final receiverName =
        receiverData?['name']?.toString() ??
        receiverData?['username']?.toString() ??
        'User';

    await _firestore
        .collection('users')
        .doc(senderId)
        .collection('notifications')
        .add({
      'type': 'follow_accepted',
      'senderId': receiverId,
      'senderName': receiverName,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // REJECT FOLLOW REQUEST
  // =========================================================
  Future<void> rejectFollowRequest(String requestId) async {
    final currentUserId = _uid;

    if (currentUserId == null) return;

    final requestRef =
        _firestore.collection('followRequests').doc(requestId);

    final requestSnapshot = await requestRef.get();

    if (!requestSnapshot.exists) return;

    final data = requestSnapshot.data();

    if (data == null) return;

    final receiverId = data['receiverId']?.toString();

    // Only receiver can reject
    if (receiverId != currentUserId) return;

    await requestRef.update({
      'status': 'rejected',
      'rejectedAt': FieldValue.serverTimestamp(),
    });
  }

  // =========================================================
  // UNFOLLOW USER
  // =========================================================
  Future<void> unfollowUser(String targetUserId) async {
    final currentUserId = _uid;

    if (currentUserId == null || currentUserId == targetUserId) return;

    final followerRef = _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId);

    final followingRef = _firestore
        .collection('users')
        .doc(currentUserId)
        .collection('following')
        .doc(targetUserId);

    // Check whether they are actually following
    final followerSnapshot = await followerRef.get();

    if (!followerSnapshot.exists) return;

    final batch = _firestore.batch();

    batch.delete(followerRef);
    batch.delete(followingRef);

    batch.set(
      _firestore.collection('users').doc(currentUserId),
      {
        'followingCount': FieldValue.increment(-1),
      },
      SetOptions(merge: true),
    );

    batch.set(
      _firestore.collection('users').doc(targetUserId),
      {
        'followersCount': FieldValue.increment(-1),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  // =========================================================
  // FOLLOW STATUS
  // none | requested | following
  // =========================================================
  Stream<String> followStatus(String targetUserId) {
    final currentUserId = _uid;

    if (currentUserId == null || currentUserId == targetUserId) {
      return Stream.value('none');
    }

    return _firestore
        .collection('users')
        .doc(targetUserId)
        .collection('followers')
        .doc(currentUserId)
        .snapshots()
        .asyncMap((followerDoc) async {
      // Already following
      if (followerDoc.exists) {
        return 'following';
      }

      // Check pending request
      final pendingRequest = await _firestore
          .collection('followRequests')
          .where('senderId', isEqualTo: currentUserId)
          .where('receiverId', isEqualTo: targetUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (pendingRequest.docs.isNotEmpty) {
        return 'requested';
      }

      return 'none';
    });
  }

  // =========================================================
  // FOLLOWERS STREAM
  // =========================================================
  Stream<QuerySnapshot<Map<String, dynamic>>> followersStream(
      String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('followers')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // =========================================================
  // FOLLOWING STREAM
  // =========================================================
  Stream<QuerySnapshot<Map<String, dynamic>>> followingStream(
      String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('following')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // =========================================================
  // RECEIVED FOLLOW REQUESTS
  // =========================================================
  Stream<QuerySnapshot<Map<String, dynamic>>> receivedRequestsStream() {
    final currentUserId = _uid;

    if (currentUserId == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('followRequests')
        .where('receiverId', isEqualTo: currentUserId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}

