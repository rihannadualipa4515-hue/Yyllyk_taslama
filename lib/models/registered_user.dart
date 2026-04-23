class RegisteredUser {
  const RegisteredUser({
    required this.id,
    required this.username,
    required this.email,
    required this.createdAtMs,
    this.syncedAtMs,
  });

  final String id;
  final String username;
  final String email;
  final int createdAtMs;
  final int? syncedAtMs;

  RegisteredUser copyWith({
    String? id,
    String? username,
    String? email,
    int? createdAtMs,
    int? syncedAtMs,
  }) {
    return RegisteredUser(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      syncedAtMs: syncedAtMs ?? this.syncedAtMs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'email': email,
        'createdAtMs': createdAtMs,
        'syncedAtMs': syncedAtMs,
      };

  static RegisteredUser fromJson(Map<String, dynamic> json) {
    return RegisteredUser(
      id: (json['id'] as String?) ?? '',
      username: (json['username'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      createdAtMs: (json['createdAtMs'] as int?) ?? 0,
      syncedAtMs: json['syncedAtMs'] as int?,
    );
  }
}
