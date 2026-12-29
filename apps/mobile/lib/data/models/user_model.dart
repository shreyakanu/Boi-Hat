class UserModel {
  final String id;
  final String name;
  final String? username;
  final String? email;
  final String? phone;
  final String role;
  final String? avatarUrl;
  final bool isVerified;

  const UserModel({
    required this.id,
    required this.name,
    this.username,
    this.email,
    this.phone,
    this.role = 'user',
    this.avatarUrl,
    this.isVerified = false,
  });

  String get displayName {
    if (name.trim().isNotEmpty) return name.trim();
    if (username != null && username!.trim().isNotEmpty) return username!.trim();
    if (email != null && email!.trim().isNotEmpty) return email!.trim();
    if (phone != null && phone!.trim().isNotEmpty) return phone!.trim();
    return 'বই-হাট ইউজার';
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? json['full_name'] ?? json['fullName'] ?? '').toString(),
      username: json['username']?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString(),
      role: (json['role'] ?? 'user').toString().toLowerCase(),
      avatarUrl: (json['avatar_url'] ?? json['avatarUrl'])?.toString(),
      isVerified: json['is_verified'] == true || json['isVerified'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'email': email,
        'phone': phone,
        'role': role,
        'avatar_url': avatarUrl,
        'is_verified': isVerified,
      };
}
