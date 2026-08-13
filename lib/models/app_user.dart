// ============================================================================
// models/app_user.dart
// ----------------------------------------------------------------------------
// The `AppUser` model maps to a row in the `users` MySQL table, served by the
// backend API as a JSON object. `uid` is the row id (stringified). The `role`
// field drives the simple UI permission logic (e.g. hiding "Delete" for
// field_viewer).
// ============================================================================

/// A staff account backed by the backend `users` table.
class AppUser {
  final String uid; // backend user id (row id, as a string)
  final String name;
  final String role; // "admin" | "storekeeper"
  final String office;

  const AppUser({
    required this.uid,
    required this.name,
    required this.role,
    required this.office,
  });

  /// Builds an [AppUser] from the API's user JSON object.
  factory AppUser.fromJson(Map<String, dynamic> data) {
    return AppUser(
      uid: data['uid'] as String? ?? '',
      name: data['name'] as String? ?? '',
      role: data['role'] as String? ?? 'field_viewer',
      office: data['office'] as String? ?? '',
    );
  }

  /// Converts this [AppUser] to a JSON map for API calls.
  Map<String, dynamic> toJson() {
    return {'uid': uid, 'name': name, 'role': role, 'office': office};
  }

  /// Whether this user is allowed to delete assets (admin-only).
  bool get canDelete => role == 'admin';

  /// Whether this user can create/edit assets (admin-only). Storekeepers are
  /// read-only: they can view everything but not add or change assets.
  bool get canEdit => role == 'admin';
}
