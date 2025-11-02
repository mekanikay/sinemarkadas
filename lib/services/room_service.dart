import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/room_model.dart';

class RoomService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Oda koleksiyonu referansı
  CollectionReference get _roomsCollection => _firestore.collection('rooms');

  // Yeni oda oluştur
  Future<RoomModel?> createRoom({
    required String name,
    String? password,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      // Yeni oda verisi
      final now = DateTime.now();
      final roomData = {
        'name': name,
        'password': password,
        'hostId': currentUser.uid,
        'hostName': currentUser.displayName ?? 'Anonim',
        'participants': [currentUser.uid], // Host otomatik katılır
        'currentVideoUrl': null,
        'currentTimestamp': 0,
        'isPlaying': false,
        'createdAt': Timestamp.fromDate(now),
      };

      // Firestore'a ekle
      final docRef = await _roomsCollection.add(roomData);
      
      print('✅ Firestore\'a eklendi, docRef.id: ${docRef.id}');
      
      // Oluşturulan odayı döndür
      final room = RoomModel(
        id: docRef.id,
        name: name,
        password: password,
        hostId: currentUser.uid,
        hostName: currentUser.displayName ?? 'Anonim',
        participants: [currentUser.uid],
        currentVideoUrl: null,
        currentTimestamp: 0,
        isPlaying: false,
        createdAt: now,
      );
      
      print('✅ RoomModel oluşturuldu: ${room.id}');
      return room;
    } catch (e, stackTrace) {
      print('❌ Oda oluşturma hatası: $e');
      print('❌ Stack trace: $stackTrace');
      return null;
    }
  }

  // Odaya katıl
  Future<bool> joinRoom({
    required String roomId,
    String? password,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        throw Exception('Kullanıcı oturum açmamış');
      }

      // Odayı al
      final roomDoc = await _roomsCollection.doc(roomId).get();
      if (!roomDoc.exists) {
        throw Exception('Oda bulunamadı');
      }

      final room = RoomModel.fromFirestore(roomDoc);

      // Şifre kontrolü
      if (room.password != null && room.password != password) {
        throw Exception('Yanlış şifre');
      }

      // Kullanıcı zaten odada mı?
      if (room.participants.contains(currentUser.uid)) {
        return true; // Zaten katılmış
      }

      // Kullanıcıyı odaya ekle
      await _roomsCollection.doc(roomId).update({
        'participants': FieldValue.arrayUnion([currentUser.uid]),
      });

      return true;
    } catch (e) {
      print('Odaya katılma hatası: $e');
      return false;
    }
  }

  // Odadan ayrıl
  Future<bool> leaveRoom(String roomId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return false;

      // Kullanıcıyı odadan çıkar
      await _roomsCollection.doc(roomId).update({
        'participants': FieldValue.arrayRemove([currentUser.uid]),
      });

      // Eğer oda boşaldıysa, odayı sil
      final roomDoc = await _roomsCollection.doc(roomId).get();
      final room = RoomModel.fromFirestore(roomDoc);
      if (room.participants.isEmpty) {
        await _roomsCollection.doc(roomId).delete();
      }

      return true;
    } catch (e) {
      print('Odadan ayrılma hatası: $e');
      return false;
    }
  }

  // Oda bilgilerini güncelle (video URL, timestamp, play/pause)
  Future<bool> updateRoom({
    required String roomId,
    String? videoUrl,
    int? timestamp,
    bool? isPlaying,
  }) async {
    try {
      Map<String, dynamic> updates = {};
      
      if (videoUrl != null) updates['currentVideoUrl'] = videoUrl;
      if (timestamp != null) updates['currentTimestamp'] = timestamp;
      if (isPlaying != null) updates['isPlaying'] = isPlaying;

      if (updates.isNotEmpty) {
        await _roomsCollection.doc(roomId).update(updates);
      }

      return true;
    } catch (e) {
      print('Oda güncelleme hatası: $e');
      return false;
    }
  }

  // Oda bilgilerini dinle (real-time)
  Stream<RoomModel?> getRoomStream(String roomId) {
    return _roomsCollection.doc(roomId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return RoomModel.fromFirestore(snapshot);
    });
  }

  // Tüm odaları listele
  Stream<List<RoomModel>> getAllRooms() {
    return _roomsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => RoomModel.fromFirestore(doc))
          .toList();
    });
  }

  // Kullanıcının odalarını listele
  Stream<List<RoomModel>> getUserRooms() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.value([]);
    }

    return _roomsCollection
        .where('participants', arrayContains: currentUser.uid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => RoomModel.fromFirestore(doc))
          .toList();
    });
  }
}
