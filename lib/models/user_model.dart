/// Model class representing an app user's profile data stored in Firestore.
class UserModel {
  final String _uid;
  final String _name;
  final String _email;
  final String? _photoUrl;

  UserModel({
    required String uid,
    required String name,
    required String email,
    String? photoUrl,
  })  : _uid = uid,
        _name = name,
        _email = email,
        _photoUrl = photoUrl;

  /// Named constructor used right after Sign Up, before extra profile
  /// fields (like a photo) have been set.
  UserModel.newUser({
    required String uid,
    required String name,
    required String email,
  })  : _uid = uid,
        _name = name,
        _email = email,
        _photoUrl = null;

  String get uid => _uid;
  String get name => _name;
  String get email => _email;
  String? get photoUrl => _photoUrl;

  Map<String, dynamic> toMap() {
    return {
      'uid': _uid,
      'name': _name,
      'email': _email,
      'photoUrl': _photoUrl,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      photoUrl: map['photoUrl'],
    );
  }

  UserModel copyWith({String? name, String? photoUrl}) {
    return UserModel(
      uid: _uid,
      name: name ?? _name,
      email: _email,
      photoUrl: photoUrl ?? _photoUrl,
    );
  }
}
