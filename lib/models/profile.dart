import '../config.dart';

/// The signed-in member's profile (stored in users/{uid}).
class Profile {
  const Profile({
    required this.uid,
    required this.name,
    required this.phone,
    required this.role,
    required this.blocked,
    required this.canModerate,
    required this.canManageChannels,
  });

  final String uid;
  final String name;
  final String phone;
  final String role; // main_admin | sub_admin | member
  final bool blocked;
  final bool canModerate;
  final bool canManageChannels;

  factory Profile.fromDoc(String uid, Map<String, dynamic>? data) {
    final d = data ?? const <String, dynamic>{};
    final perms = (d['subPerms'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    return Profile(
      uid: uid,
      name: (d['name'] as String?) ?? '',
      phone: (d['phone'] as String?) ?? '',
      role: (d['role'] as String?) ?? 'member',
      blocked: d['blocked'] == true,
      canModerate: perms[permModeratePosts] == true,
      canManageChannels: perms[permManageChannels] == true,
    );
  }

  bool get isMain => role == 'main_admin';
  bool get isSub => role == 'sub_admin';
  bool get isAdmin => isMain || isSub;
  bool get canDeletePosts => isMain || (isSub && canModerate);
  bool get canEditChannels => isMain || (isSub && canManageChannels);
  String get displayName => name.isNotEmpty ? name : 'Member';

  String get roleLabel {
    if (isMain) return 'Main Admin';
    if (isSub) return 'Sub Admin';
    return 'Member';
  }
}
