import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/models/member.dart';
import '../domain/rules/letters.dart';
import '../providers/profile_provider.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';

/// Renders [member]'s live avatar photo (watched by uid, not embedded in
/// the [Member] snapshot itself) if one is set, falling back to the
/// initials-on-color circle otherwise. Live-watching by uid means a
/// photo you set on the profile screen shows up immediately everywhere
/// that member appears — task cards, comments, presence, invite lists —
/// without needing every place a [Member] is stored to carry image
/// bytes too.
class MemberAvatar extends ConsumerWidget {
  final Member member;
  final double size;

  const MemberAvatar({super.key, required this.member, this.size = 26});

  /// Null for a photo that can't be read: the initials are a fine avatar.
  static Uint8List? _decode(String photo) {
    try {
      return base64Decode(photo);
    } on FormatException catch (e) {
      debugPrint('Unreadable avatar photo: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photoB64 = ref.watch(memberPhotoProvider(member.id)).value;
    final bytes = photoB64 == null || photoB64.isEmpty ? null : _decode(photoB64);

    final arabic = hasArabicLetters(member.initials);
    // The initials are a picture: they stay as large as the circle allows.
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          // Always keep the color fill, even when showing a photo: a photo
          // with any transparent pixels (a PNG with a transparent
          // background, a decode failure, a not-fully-loaded frame) would
          // otherwise show through as a see-through hole instead of a
          // reasonable-looking avatar.
          // Stored colour mapped to its Grid swatch; Firestore keeps the original.
          color: displayColor(member.color),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: bytes != null
            ? Image.memory(bytes, width: size, height: size, fit: BoxFit.cover)
            : Text(
                // Arabic letters would join up into what looks like a word, so a
                // hair space keeps them apart.
                arabic ? member.initials.split('').join('\u200A') : member.initials,
                style: AppTextStyles.caption(color: Colors.white)
                    .copyWith(fontSize: size * (arabic ? 0.34 : 0.38), fontWeight: FontWeight.w600),
              ),
      ),
    );
  }
}
