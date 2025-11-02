import 'package:cloud_firestore/cloud_firestore.dart';

class RoomModel {
  final String id;
  final String name;
  final String? password;
  final String hostId;
  final String hostName;
  final List<String> participants;
  final String? currentVideoUrl;
  final int currentTimestamp; // Saniye cinsinden video pozisyonu
  final bool isPlaying;
  final DateTime createdAt;

  RoomModel({
    required this.id,
    required this.name,
    this.password,
    required this.hostId,
    required this.hostName,
    required this.participants,
    this.currentVideoUrl,
    this.currentTimestamp = 0,
    this.isPlaying = false,
    required this.createdAt,
  });

  // Firestore'dan veri çekme
  factory RoomModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return RoomModel(
      id: doc.id,
      name: data['name'] ?? '',
      password: data['password'],
      hostId: data['hostId'] ?? '',
      hostName: data['hostName'] ?? '',
      participants: List<String>.from(data['participants'] ?? []),
      currentVideoUrl: data['currentVideoUrl'],
      currentTimestamp: data['currentTimestamp'] ?? 0,
      isPlaying: data['isPlaying'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  // Firestore'a veri gönderme
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'password': password,
      'hostId': hostId,
      'hostName': hostName,
      'participants': participants,
      'currentVideoUrl': currentVideoUrl,
      'currentTimestamp': currentTimestamp,
      'isPlaying': isPlaying,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  // Kopya oluşturma (güncelleme için)
  RoomModel copyWith({
    String? id,
    String? name,
    String? password,
    String? hostId,
    String? hostName,
    List<String>? participants,
    String? currentVideoUrl,
    int? currentTimestamp,
    bool? isPlaying,
    DateTime? createdAt,
  }) {
    return RoomModel(
      id: id ?? this.id,
      name: name ?? this.name,
      password: password ?? this.password,
      hostId: hostId ?? this.hostId,
      hostName: hostName ?? this.hostName,
      participants: participants ?? this.participants,
      currentVideoUrl: currentVideoUrl ?? this.currentVideoUrl,
      currentTimestamp: currentTimestamp ?? this.currentTimestamp,
      isPlaying: isPlaying ?? this.isPlaying,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
