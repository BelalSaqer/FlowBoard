/// The signed-in account.
class AuthUser {
  final String uid;
  final String? email;
  final String? displayName;

  /// True for guests.
  final bool isAnonymous;

  const AuthUser({required this.uid, this.email, this.displayName, this.isAnonymous = false});

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.uid == uid &&
      other.email == email &&
      other.displayName == displayName &&
      other.isAnonymous == isAnonymous;

  @override
  int get hashCode => Object.hash(uid, email, displayName, isAnonymous);
}
