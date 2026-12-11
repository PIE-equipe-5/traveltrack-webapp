/// Rôle de l'utilisateur, lu dans les App Metadata Supabase (`role`) :
/// 'user' (par défaut), 'editor' ou 'admin'. Modifiable depuis la table
/// `user_roles` dans Supabase (voir backend/supabase/004_user_roles.sql).
enum UserRole {
  user,
  editor,
  admin;

  /// Rôle absent ou inconnu : simple joueur.
  static UserRole fromAppMetadata(Map<String, dynamic>? appMetadata) {
    final roleName = appMetadata?['role'];
    return UserRole.values.firstWhere(
      (userRole) => userRole.name == roleName,
      orElse: () => UserRole.user,
    );
  }

  /// Seuls les admins et les éditeurs accèdent au formulaire de quête.
  bool get canCreateQuests => this == UserRole.admin || this == UserRole.editor;
}
