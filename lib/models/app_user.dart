class AppUser {
  final int? id;
  final String username;
  final String password;
  final String fullName;
  final String role; // 'admin' or 'user'
  final int? donorId;

  const AppUser({
    this.id,
    required this.username,
    required this.password,
    required this.fullName,
    required this.role,
    this.donorId,
  });

  bool get isAdmin => role == 'admin';

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'full_name': fullName,
      'role': role,
      'donor_id': donorId,
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: map['id'] as int?,
      username: map['username'] as String,
      password: map['password'] as String,
      fullName: map['full_name'] as String,
      role: map['role'] as String,
      donorId: map['donor_id'] as int?,
    );
  }
}
