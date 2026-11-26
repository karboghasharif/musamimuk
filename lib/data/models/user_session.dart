import 'package:musamimuk/core/network/api_utils.dart';

/// Stored user session (from login, register, guest-login, or session refresh).
class UserSession {
  final int id;
  final String? name;
  final String? email;
  final String? image;
  final String? country;
  final String? bio;
  final int? roleId;
  final String? role;
  final String? roleLabel;
  final bool isGuest;
  final bool canAccessAdminPortal;
  final String? subscriptionPlan;

  const UserSession({
    required this.id,
    this.name,
    this.email,
    this.image,
    this.country,
    this.bio,
    this.roleId,
    this.role,
    this.roleLabel,
    this.isGuest = false,
    this.canAccessAdminPortal = false,
    this.subscriptionPlan,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'image': image,
        'country': country,
        'bio': bio,
        'role_id': roleId,
        'role': role,
        'role_label': roleLabel,
        'is_guest': isGuest,
        'can_access_admin_portal': canAccessAdminPortal,
        'subscription_plan': subscriptionPlan,
      };

  factory UserSession.fromJson(Map<String, dynamic> json) {
    // Unwrap accidental `{ user: {...} }` nesting (session refresh bug).
    final nested = json['user'];
    final source = nested is Map
        ? nested.cast<String, dynamic>()
        : json;
    final name = apiParseString(source['name']).trim();
    final email = apiParseString(source['email']).trim();
    final image = apiParseString(source['image']).trim();
    final country = apiParseString(source['country']).trim();
    final bio = apiParseString(source['bio']).trim();
    final role = apiParseString(source['role']).trim();
    final roleLabel = apiParseString(source['role_label']).trim();
    final plan = apiParseString(source['subscription_plan']).trim();
    return UserSession(
      id: apiParseInt(source['id']),
      name: name.isEmpty ? null : name,
      email: email.isEmpty ? null : email,
      image: _normOpt(image.isEmpty ? null : image),
      country: country.isEmpty ? null : country,
      bio: bio.isEmpty ? null : bio,
      roleId: source['role_id'] == null ? null : apiParseInt(source['role_id']),
      role: role.isEmpty ? null : role,
      roleLabel: roleLabel.isEmpty ? null : roleLabel,
      isGuest: _resolveIsGuest(source),
      canAccessAdminPortal:
          apiParseBool(source['can_access_admin_portal']) ?? false,
      subscriptionPlan: plan.isEmpty ? null : plan,
    );
  }

  /// Prefer explicit `is_guest`; fall back to guest role id (4) or `role` slug.
  static bool _resolveIsGuest(Map<String, dynamic> json) {
    final explicit = apiParseBool(json['is_guest']);
    if (explicit != null) return explicit;
    final roleId = (json['role_id'] is int)
        ? json['role_id'] as int
        : int.tryParse(json['role_id']?.toString() ?? '');
    if (roleId == 4) return true;
    return (json['role']?.toString().toLowerCase() == 'guest');
  }

  static String? _normOpt(String? u) {
    if (u == null || u.trim().isEmpty) return u;
    return normalizePublicStorageUrl(u);
  }
}
