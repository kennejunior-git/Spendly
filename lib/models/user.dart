class AppUser {
  final int id;
  final String name;
  final String email;
  final double monthlyBudget;
  final String currency;

  /// When the profile photo on the server was last changed (null = no photo).
  final String? avatarVersion;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.monthlyBudget,
    required this.currency,
    this.avatarVersion,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as int,
    name: json['name'] as String,
    email: json['email'] as String,
    monthlyBudget: (json['monthly_budget'] as num?)?.toDouble() ?? 1500,
    currency: (json['currency'] as String?) ?? 'USD',
    avatarVersion: json['avatar_updated_at'] as String?,
  );
}
