import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String about;
  final String photoUrl;

  final bool isOnline;
  final Timestamp? lastSeen;

  final String fcmToken;
  final Timestamp? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.about = 'Hey there! I am using ChatApp',
    this.photoUrl = '',
    this.isOnline = false,
    this.lastSeen,
    this.fcmToken = '',
    this.createdAt,
  });

  factory UserModel.fromMap(
      Map<String, dynamic> map,
      ) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      about: map['about'] ??
          'Hey there! I am using ChatApp',
      photoUrl: map['photoUrl'] ?? '',
      isOnline: map['isOnline'] == true,
      lastSeen: map['lastSeen'] is Timestamp
          ? map['lastSeen']
          : null,
      fcmToken: map['fcmToken'] ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? map['createdAt']
          : null,
    );
  }

  factory UserModel.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data() ?? {};

    return UserModel.fromMap(data);
  }

  UserModel copyWith({
    bool? isOnline,
    Timestamp? lastSeen,
  }) {
    return UserModel(
      uid: uid,
      name: name,
      email: email,
      about: about,
      photoUrl: photoUrl,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      fcmToken: fcmToken,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'about': about,
      'photoUrl': photoUrl,
      'isOnline': isOnline,
      'lastSeen': lastSeen,
      'fcmToken': fcmToken,
      'createdAt': createdAt,
    };
  }
}