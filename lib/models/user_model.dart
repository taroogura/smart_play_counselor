class UserModel {
  final String uid;
  final String parentName;

  UserModel({
    required this.uid,
    required this.parentName,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'parentName': parentName,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String uid) {
    return UserModel(
      uid: uid,
      parentName: map['parentName'] ?? '',
    );
  }
}
