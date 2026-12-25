import 'package:material_ui/material_ui.dart';

import '../../domain/stored_colors.dart';
import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_metrics.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/identity_colors.dart';
import '../content_text.dart';
import '../google_icon.dart';
import '../grid_controls.dart';
import '../shell/page_header.dart';

/// Pieces of the profile screen: the identity block, the guest account
/// section and the avatar colour dialog. The screen (state, uploads and
/// Firestore writes) lives in screens/profile_screen.dart.

/// Avatar with the upload button, name, @username and email.
class ProfileIdentity extends StatelessWidget {
  final Widget avatar;
  final String name;
  final String? username;
  final String email;
  final VoidCallback onUploadPhoto;
  final VoidCallback onEditName;
  final VoidCallback onEditUsername;
  const ProfileIdentity({
    super.key,
    required this.avatar,
    required this.name,
    required this.username,
    required this.email,
    required this.onUploadPhoto,
    required this.onEditName,
    required this.onEditUsername,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final hasUsername = username != null && username!.isNotEmpty;
    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            avatar,
            PositionedDirectional(
              end: -4,
              bottom: -4,
              child: Tooltip(
                message: context.l10n.uploadPhoto,
                child: Material(
                  color: c.canvas,
                  shape: CircleBorder(side: BorderSide(color: c.ink, width: 1.5)),
                  child: InkWell(
                    onTap: onUploadPhoto,
                    customBorder: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: Icon(Icons.photo_camera_outlined, size: 18, color: c.ink),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onEditName,
                borderRadius: BorderRadius.circular(AppRadii.tag),
                child: ContentText(name, style: AppTextStyles.title(color: c.ink)),
              ),
              const SizedBox(height: 2),
              InkWell(
                onTap: onEditUsername,
                borderRadius: BorderRadius.circular(AppRadii.tag),
                child: Text(
                  hasUsername ? '@$username' : context.l10n.setUsername,
                  textDirection: hasUsername ? TextDirection.ltr : null,
                  style: AppTextStyles.bodyStrong(color: c.ink)
                      .copyWith(decoration: hasUsername ? null : TextDecoration.underline, decorationColor: c.ink),
                ),
              ),
              const SizedBox(height: 2),
              Text(email, style: AppTextStyles.body(color: c.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shown to guest accounts only: why and how to link Google.
class GuestAccountSection extends StatelessWidget {
  final VoidCallback onLinkGoogle;
  const GuestAccountSection({super.key, required this.onLinkGoogle});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridSectionHeader(title: context.l10n.account),
        const SizedBox(height: 12),
        Text(context.l10n.guestAccountBody, style: AppTextStyles.body(color: c.muted)),
        const SizedBox(height: 12),
        LineButton(
          label: context.l10n.linkGoogle,
          leading: const GoogleIcon(),
          expand: true,
          height: 48,
          onPressed: onLinkGoogle,
        ),
      ],
    );
  }
}

/// The avatar colour picker: the stored palette values, each drawn as its
/// Grid swatch, with the current one ringed and ticked.
Future<Color?> showAvatarColorDialog(BuildContext context, Color current) {
  return showDialog<Color>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.avatarColour),
      content: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final c in StoredColors.avatarPalette)
            Semantics(
              button: true,
              selected: c.toARGB32() == current.toARGB32(),
              label: colorName(context.l10n, c),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(c),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: c.toARGB32() == current.toARGB32() ? AppColors.of(context).ink : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(color: displayColor(c), shape: BoxShape.circle),
                    child: c.toARGB32() == current.toARGB32()
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                ),
              ),
            ),
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(context.l10n.cancel))],
    ),
  );
}
