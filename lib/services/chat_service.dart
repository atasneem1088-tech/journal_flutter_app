import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Current logged-in user's ID
  String get currentUserId {
    return _auth.currentUser!.uid;
  }

  // ------------------------------------------------------------
  // CREATE A CONSISTENT CONVERSATION ID
  // ------------------------------------------------------------

  String getConversationId(String userId1, String userId2) {
    final ids = [userId1, userId2]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  // ------------------------------------------------------------
  // SEND MESSAGE
  // ------------------------------------------------------------

  Future<void> sendMessage({
    required String receiverId,
    required String text,
  }) async {
    final trimmedText = text.trim();

    if (trimmedText.isEmpty) {
      return;
    }

    final senderId = currentUserId;

    final conversationId = getConversationId(senderId, receiverId);

    final conversationRef =
        _firestore.collection('conversations').doc(conversationId);

    final messageRef = conversationRef.collection('messages').doc();

    final now = Timestamp.now();

    // Fetch sender & receiver profile info (for instant display in list)
    final senderDoc =
        await _firestore.collection('users').doc(senderId).get();
    final receiverDoc =
        await _firestore.collection('users').doc(receiverId).get();

    final senderData = senderDoc.data() ?? {};
    final receiverData = receiverDoc.data() ?? {};

    // Create / update conversation
    await conversationRef.set(
      {
        'participants': [senderId, receiverId],
        'lastMessage': trimmedText,
        'lastMessageTime': now,
        'lastMessageSenderId': senderId,
        'participantInfo': {
          senderId: {
            'name': senderData['name'] ?? 'User',
            'profileImage': senderData['profileImage'],
          },
          receiverId: {
            'name': receiverData['name'] ?? 'User',
            'profileImage': receiverData['profileImage'],
          },
        },
      },
      SetOptions(merge: true),
    );

    // Add message
    await messageRef.set({
      'senderId': senderId,
      'receiverId': receiverId,
      'text': trimmedText,
      'createdAt': now,
      'isRead': false,
    });
  }

  // ------------------------------------------------------------
  // REAL-TIME MESSAGES
  // ------------------------------------------------------------

  Stream<List<MessageModel>> getMessages(String otherUserId) {
    final conversationId = getConversationId(currentUserId, otherUserId);

    return _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) {
            return snapshot.docs
                .map((doc) => MessageModel.fromFirestore(doc))
                .toList();
          },
        );
  }

  // ------------------------------------------------------------
  // MARK MESSAGE AS READ
  // ------------------------------------------------------------

  Future<void> markMessageAsRead(String otherUserId) async {
    final conversationId = getConversationId(currentUserId, otherUserId);

    final messagesSnapshot = await _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .get();

    if (messagesSnapshot.docs.isEmpty) {
      return;
    }

    final batch = _firestore.batch();

    for (final doc in messagesSnapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  // ------------------------------------------------------------
  // GET USER'S CONVERSATIONS
  // ------------------------------------------------------------

  Stream<QuerySnapshot<Map<String, dynamic>>> getConversations() {
    return _firestore
        .collection('conversations')
        .where('participants', arrayContains: currentUserId)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }
  // ------------------------------------------------------------
// GET UNREAD MESSAGE COUNT
// ------------------------------------------------------------

Stream<int> getUnreadMessageCount(String otherUserId) {
  final conversationId =
      getConversationId(currentUserId, otherUserId);

  return _firestore
      .collection('conversations')
      .doc(conversationId)
      .collection('messages')
      .where(
        'receiverId',
        isEqualTo: currentUserId,
      )
      .where(
        'isRead',
        isEqualTo: false,
      )
      .snapshots()
      .map(
        (snapshot) => snapshot.docs.length,
      );
}

  // ------------------------------------------------------------
  // GET OTHER USER ID FROM CONVERSATION
  // ------------------------------------------------------------

  String getOtherUserId(List<dynamic> participants) {
    return participants.firstWhere((id) => id != currentUserId);
  }
}