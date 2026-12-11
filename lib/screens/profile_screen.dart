import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/failures.dart';
import '../domain/models/user_profile.dart';
import '../platform/photo_picker.dart';
import '../providers/failure_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/session_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/grid_controls.dart';
import '../widgets/member_avatar.dart';
import '../widgets/profile/profile_sections.dart';
import '../widgets/shell/app_shell.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/shell/shell_tabs.dart';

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
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit name'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || !mounted) return;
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
        title: const Text('Avatar options'),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.of(context).pop('color'), child: const Text('Pick a colour')),
          if (hasPhoto)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop('remove'),
              child: Text('Remove photo', style: TextStyle(color: AppColors.of(context).overdue)),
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
    final photo = await pickPhoto(noun: 'photo', maxBytes: _maxPhotoBytes, quality: 82);
    if (photo != null && mounted) await ref.read(profileActionsProvider(uid)).setPhoto(photo);
  });

  Future<void> _editUsername(String uid, String? currentUsername) async {
    final controller = TextEditingController(text: currentUsername ?? '');
    final newUsername = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose a username'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(prefixText: '@', hintText: 'letters, numbers, underscore'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (newUsername == null || newUsername.isEmpty || !mounted) return;

    // Uniqueness is the rules' job. This only slows down rapid retries.
    final now = DateTime.now();
    if (_lastUsernameAttempt != null && now.difference(_lastUsernameAttempt!) < const Duration(seconds: 3)) {
      _say('Slow down a moment before trying another username.');
      return;
    }
    _lastUsernameAttempt = now;

    await ref.attempt(() async {
      final claimed = await ref.read(profileActionsProvider(uid)).claimUsername(newUsername, previous: currentUsername);
      if (mounted) _say('Username set to @$claimed');
    });
  }

  Future<void> _linkGoogle(String uid) => ref.attempt(() async {
    await ref.read(profileActionsProvider(uid)).linkGoogle();
    if (mounted) _say('Account linked — you can now sign in with Google.');
  });

  Future<void> _signOut() async {
    final nav = Navigator.of(context);
    if (await ref.attempt(ref.read(sessionProvider).signOut)) nav.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final member = ref.watch(currentMemberProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final pad = shellPagePadding(context);

    return AppShell(
      active: ShellTab.profile,
      body: member.when(
        data: (me) {
          final loaded = ref.watch(userProfileProvider(me.id)).valueOrNull;
          if (!_bioLoaded && loaded != null) {
            _bioController.text = loaded.bio;
            _bioLoaded = true;
          }
          final profile = loaded ?? const UserProfile();
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              ShellPageHeader(
                title: 'Profile',
                actions: [
                  IconButton(
                    onPressed: () => _avatarOptionsMenu(me.id, me.color, profile.hasPhoto),
                    tooltip: 'Avatar options',
                    icon: Icon(Icons.more_horiz, color: c.ink),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProfileIdentity(
                          avatar: MemberAvatar(member: me, size: 88),
                          name: me.name,
                          username: profile.username,
                          email: user?.email ?? 'Guest account',
                          onUploadPhoto: () => _uploadPhoto(me.id),
                          onEditName: () => _editName(me.id, me.name),
                          onEditUsername: () => _editUsername(me.id, profile.username),
                        ),
                        const SizedBox(height: 32),
                        const GridSectionHeader(title: 'Bio'),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _bioController,
                          maxLines: 3,
                          maxLength: _maxBioLength,
                          style: AppTextStyles.body(color: c.ink),
                          decoration: const InputDecoration(hintText: 'A line about you', counterText: ''),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _saveBio(me.id),
                          onTapOutside: (_) => _saveBio(me.id),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_bioController.text.length} / $_maxBioLength',
                          textAlign: TextAlign.right,
                          style: AppTextStyles.small(color: c.muted),
                        ),
                        const SizedBox(height: 24),
                        const GridSectionHeader(title: 'Theme'),
                        const SizedBox(height: 12),
                        GridSegmented<ThemeMode>(
                          expand: true,
                          height: 44,
                          selected: themeMode,
                          onChanged: (m) => ref.read(themeModeProvider.notifier).setThemeMode(m),
                          segments: const [
                            GridSegment(value: ThemeMode.light, label: 'Light'),
                            GridSegment(value: ThemeMode.dark, label: 'Dark'),
                            GridSegment(value: ThemeMode.system, label: 'System'),
                          ],
                        ),
                        if (user != null && user.isAnonymous) ...[
                          const SizedBox(height: 32),
                          GuestAccountSection(onLinkGoogle: () => _linkGoogle(me.id)),
                        ],
                        const SizedBox(height: 32),
                        SignalButton(
                          label: 'Edit profile',
                          icon: Icons.edit_outlined,
                          expand: true,
                          height: 48,
                          onPressed: () => _editName(me.id, me.name),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 48,
                          child: TextButton.icon(
                            onPressed: _signOut,
                            style: TextButton.styleFrom(foregroundColor: c.overdue, textStyle: AppTextStyles.button()),
                            icon: const Icon(Icons.logout, size: 20),
                            label: const Text('Sign out'),
                          ),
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
        error: (e, _) => Center(
          child: Text(failureMessage(e), style: AppTextStyles.body(color: c.overdue)),
        ),
      ),
    );
  }
}
