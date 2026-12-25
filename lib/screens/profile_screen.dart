import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/app_message.dart';
import '../domain/models/user_profile.dart';
import '../domain/rules/start_language.dart';
import '../l10n/l10n.dart';
import '../platform/photo_picker.dart';
import '../providers/email_provider.dart';
import '../providers/failure_provider.dart';
import '../providers/language_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/session_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/account/delete_account_dialog.dart';
import '../widgets/account/sign_out.dart';
import '../widgets/ask_for_text_dialog.dart';
import '../widgets/content_text.dart';
import '../widgets/grid_controls.dart';
import '../widgets/member_avatar.dart';
import '../widgets/privacy_link.dart';
import '../widgets/profile/profile_sections.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';
import '../widgets/underlined_link.dart';
import '../widgets/verify_email_notice.dart';

const _maxBioLength = 160;
const _maxPhotoBytes = 180 * 1024;

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _bioController = TextEditingController();
  bool _bioLoaded = false;
  DateTime? _lastUsernameAttempt;

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  void _saveBio(String uid) => ref.attempt(() => ref.read(profileActionsProvider(uid)).setBio(_bioController.text));

  void _say(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _editName(String uid, String currentName) async {
    final newName = await askForText(context, title: context.l10n.editName, initial: currentName);
    if (newName == null || !mounted) return;
    await ref.attempt(() => ref.read(profileActionsProvider(uid)).rename(newName));
  }

  Future<void> _pickAvatarColor(String uid, Color current) async {
    final picked = await showAvatarColorDialog(context, current);
    if (picked == null || !mounted) return;
    await ref.attempt(() => ref.read(profileActionsProvider(uid)).recolor(picked));
  }

  // Uploading is not in this menu: the file dialog has to open straight from a
  // tap (see [pickPhoto]), so the camera button does it.
  Future<void> _avatarOptionsMenu(String uid, Color currentColor, bool hasPhoto) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.avatarOptions),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.of(context).pop('color'), child: Text(context.l10n.pickColour)),
          if (hasPhoto)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('remove'),
              child: Text(context.l10n.removePhoto, style: TextStyle(color: AppColors.of(context).overdue)),
            ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'color':
        await _pickAvatarColor(uid, currentColor);
      case 'remove':
        await ref.attempt(() => ref.read(profileActionsProvider(uid)).setPhoto(null));
    }
  }

  Future<void> _uploadPhoto(String uid) => ref.attempt(() async {
    final photo = await pickPhoto(tooLarge: MessageCode.photoTooLarge, maxBytes: _maxPhotoBytes, quality: 82);
    if (photo != null && mounted) await ref.read(profileActionsProvider(uid)).setPhoto(photo);
  });

  Future<void> _editUsername(String uid, String? currentUsername) async {
    final newUsername = await askForText(
      context,
      title: context.l10n.chooseUsername,
      initial: currentUsername ?? '',
      hint: context.l10n.usernameHint,
      prefix: '@',
    );
    if (newUsername == null || !mounted) return;

    // Uniqueness is the rules' job. This only slows down rapid retries.
    final now = DateTime.now();
    if (_lastUsernameAttempt != null && now.difference(_lastUsernameAttempt!) < const Duration(seconds: 3)) {
      _say(context.l10n.usernameSlowDown);
      return;
    }
    _lastUsernameAttempt = now;

    await ref.attempt(() async {
      final claimed = await ref.read(profileActionsProvider(uid)).claimUsername(newUsername);
      if (mounted) _say(context.l10n.usernameSet(claimed));
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final member = ref.watch(currentMemberProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(authStateProvider).value;
    final unverifiedEmail = ref.watch(unverifiedEmailProvider);
    final pad = shellPagePadding(context);

    return AppShell(
      active: ShellTab.profile,
      body: member.when(
        // Becoming an account reads the person again; the page stays meanwhile.
        skipLoadingOnReload: member.value != null,
        data: (member) {
          final me = member ?? ref.read(currentMemberProvider.notifier).leaving;
          if (me == null) return _Failed(context.l10n.messageUnexpected);
          final loaded = ref.watch(userProfileProvider(me.id)).value;
          if (!_bioLoaded && loaded != null) {
            _bioController.text = loaded.bio;
            _bioLoaded = true;
          }
          final profile = loaded ?? const UserProfile();
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              ShellPageHeader(
                title: context.l10n.profile,
                actions: [
                  IconButton(
                    onPressed: () => _avatarOptionsMenu(me.id, me.color, profile.hasPhoto),
                    tooltip: context.l10n.avatarOptions,
                    icon: Icon(Icons.more_horiz, color: c.ink),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProfileIdentity(
                          avatar: MemberAvatar(member: me, size: 88),
                          name: me.name,
                          username: profile.username,
                          email: user?.email ?? context.l10n.guestAccount,
                          onUploadPhoto: () => _uploadPhoto(me.id),
                          onEditName: () => _editName(me.id, me.name),
                          onEditUsername: () => _editUsername(me.id, profile.username),
                        ),
                        if (unverifiedEmail != null) ...[
                          const SizedBox(height: 24),
                          VerifyEmailNotice(email: unverifiedEmail),
                        ],
                        const SizedBox(height: 32),
                        GridSectionHeader(title: context.l10n.bio),
                        const SizedBox(height: 12),
                        ContentDirection(
                          controller: _bioController,
                          builder: (direction) => TextField(
                            controller: _bioController,
                            textDirection: direction,
                            maxLines: 3,
                            maxLength: _maxBioLength,
                            style: AppTextStyles.body(color: c.ink),
                            decoration: InputDecoration(hintText: context.l10n.bioHint, counterText: ''),
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => _saveBio(me.id),
                            onTapOutside: (_) => _saveBio(me.id),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_bioController.text.length} / $_maxBioLength',
                          textDirection: TextDirection.ltr,
                          textAlign: Directionality.of(context) == TextDirection.rtl ? TextAlign.left : TextAlign.right,
                          style: AppTextStyles.small(color: c.muted),
                        ),
                        const SizedBox(height: 24),
                        GridSectionHeader(title: context.l10n.theme),
                        const SizedBox(height: 12),
                        GridSegmented<ThemeMode>(
                          expand: true,
                          height: 44,
                          selected: themeMode,
                          onChanged: (m) => ref.read(themeModeProvider.notifier).setThemeMode(m),
                          segments: [
                            GridSegment(value: ThemeMode.light, label: context.l10n.themeLight),
                            GridSegment(value: ThemeMode.dark, label: context.l10n.themeDark),
                            GridSegment(value: ThemeMode.system, label: context.l10n.themeSystem),
                          ],
                        ),
                        const SizedBox(height: 24),
                        GridSectionHeader(title: context.l10n.language),
                        const SizedBox(height: 12),
                        GridSegmented<AppLanguage>(
                          expand: true,
                          height: 44,
                          selected: ref.watch(languageProvider),
                          onChanged: (l) => ref.read(languageProvider.notifier).choose(l),
                          segments: [for (final l in AppLanguage.values) GridSegment(value: l, label: l.ownName)],
                        ),
                        if (user != null && user.isAnonymous) ...[
                          const SizedBox(height: 32),
                          GuestAccountSection(onCreateAccount: () => showCreateAccount(context)),
                        ],
                        const SizedBox(height: 32),
                        SignalButton(
                          label: context.l10n.editProfile,
                          icon: Icons.edit_outlined,
                          expand: true,
                          height: 48,
                          onPressed: () => _editName(me.id, me.name),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 48,
                          child: TextButton.icon(
                            onPressed: () => signOutFrom(context, ref),
                            style: TextButton.styleFrom(foregroundColor: c.overdue, textStyle: AppTextStyles.button()),
                            // Flutter mirrors its arrows, but not this one.
                            icon: Transform.flip(
                              flipX: Directionality.of(context) == TextDirection.rtl,
                              child: const Icon(Icons.logout, size: 20),
                            ),
                            label: Text(context.l10n.signOut),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 24,
                          children: [
                            const PrivacyLink(),
                            UnderlinedLink(label: context.l10n.deleteAccount, onTap: () => showDeleteAccount(context)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => Center(child: CircularProgressIndicator(color: c.ink)),
        error: (e, _) => _Failed(context.l10n.failureText(e)),
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  final String text;
  const _Failed(this.text);

  @override
  Widget build(BuildContext context) => Center(
    child: Text(text, style: AppTextStyles.body(color: AppColors.of(context).overdue)),
  );
}
