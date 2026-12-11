/// The parts of a profile that only the profile screen shows. Name, initials
/// and colour are in `Member`.
class UserProfile {
  final String bio;

  /// The avatar photo as a base64 JPEG, or null when there is none.
  final String? photoBase64;
  final String? username;

  const UserProfile({this.bio = '', this.photoBase64, this.username});

  bool get hasPhoto => photoBase64?.isNotEmpty ?? false;

  @override
  bool operator ==(Object other) =>
      other is UserProfile && other.bio == bio && other.photoBase64 == photoBase64 && other.username == username;

  @override
  int get hashCode => Object.hash(bio, photoBase64, username);
}
