import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Kullanıcı koleksiyonu referansı
  CollectionReference get _usersCollection => _firestore.collection('users');

  // Kullanıcı bilgilerini al
  Future<UserModel?> getUserById(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      if (!doc.exists) return null;

      final data = doc.data() as Map<String, dynamic>;
      return UserModel(
        uid: userId,
        email: data['email'],
        displayName: data['displayName'] ?? 'Anonim Kullanıcı',
        photoURL: data['photoURL'],
      );
    } catch (e) {
      print('Kullanıcı bilgisi alma hatası: $e');
      return null;
    }
  }

  // Birden fazla kullanıcının bilgilerini al
  Future<Map<String, UserModel>> getUsersByIds(List<String> userIds) async {
    try {
      final Map<String, UserModel> users = {};

      if (userIds.isEmpty) return users;

      // Firestore'da 'in' sorgusu max 10 öğe alabilir, bu yüzden parçalayalım
      for (int i = 0; i < userIds.length; i += 10) {
        final chunk = userIds.sublist(
          i,
          i + 10 > userIds.length ? userIds.length : i + 10,
        );

        final snapshot = await _usersCollection
            .where(FieldPath.documentId, whereIn: chunk)
            .get();

        for (var doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>;
          users[doc.id] = UserModel(
            uid: doc.id,
            email: data['email'],
            displayName: data['displayName'] ?? 'Anonim Kullanıcı',
            photoURL: data['photoURL'],
          );
        }
      }

      return users;
    } catch (e) {
      print('Kullanıcı bilgileri alma hatası: $e');
      return {};
    }
  }

  // Kullanıcı bilgilerini kaydet/güncelle
  Future<bool> saveUser(UserModel user) async {
    try {
      await _usersCollection.doc(user.uid).set(user.toMap());
      return true;
    } catch (e) {
      print('Kullanıcı kaydetme hatası: $e');
      return false;
    }
  }
}
