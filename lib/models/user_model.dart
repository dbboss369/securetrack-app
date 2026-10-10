class User {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? organization;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.organization,
  });

  // Name to show on screen; never empty
  String get displayName => name.trim().isEmpty ? 'User' : name.trim();

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      organization: json['organization'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'email': email,
      'role': role,
      'organization': organization,
    };
  }
}
