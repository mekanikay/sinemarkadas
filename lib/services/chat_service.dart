import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/message_model.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Mesaj koleksiyonu referansı
  CollectionReference get _messagesCollection =>
      _firestore.collection('messages');

  // Mesaj gönder
  Future<bool> sendMessage({
    required String roomId,
    required String message,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      if (message.trim().isEmpty) {
        return false;
      }

      final messageData = {
        'roomId': roomId,
        'senderId': currentUser.uid,
        'senderName': currentUser.displayName ?? 'Anonim',
        'message': message.trim(),
        'timestamp': Timestamp.fromDate(DateTime.now()),
      };

      await _messagesCollection.add(messageData);
      return true;
    } catch (e) {
      print('Mesaj gönderme hatası: $e');
      return false;
    }
  }

  // Oda mesajlarını dinle (real-time)
  Stream<List<MessageModel>> getRoomMessages(String roomId) {
    return _messagesCollection
        .where('roomId', isEqualTo: roomId)
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageModel.fromFirestore(doc))
          .toList();
    });
  }

  // Mesajları sil (oda silindiğinde)
  Future<void> deleteRoomMessages(String roomId) async {
    try {
      final messages = await _messagesCollection
          .where('roomId', isEqualTo: roomId)
          .get();

      for (var doc in messages.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      print('Mesaj silme hatası: $e');
    }
  }
}
