import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/app_shell.dart';
import '../widgets/grid_controls.dart';
import '../widgets/member_avatar.dart';
import '../widgets/oauth_icons.dart';
import 'auth_gate.dart';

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

  void _saveBio(String uid) {
    final db = ref.read(firestoreProvider);
    db.collection('users').doc(uid).set({'bio': _bioController.text}, SetOptions(merge: true));
  }

  Future<void> _editName(String uid, String currentName) async {
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit name'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || !mounted) return;
    final db = ref.read(firestoreProvider);
    await db.collection('users').doc(uid).set(
      {'name': newName, 'initials': initialsFor(newName)},
      SetOptions(merge: true),
    );
    if (mounted) ref.invalidate(currentMemberProvider);
  }

  Future<void> _pickAvatarColor(String uid, Color current) async {
    final picked = await showDialog<Color>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose avatar colour'),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final c in AppColors.avatarPalette)
              Semantics(
                button: true,
                selected: c.toARGB32() == current.toARGB32(),
                label: 'Avatar colour',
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
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ],
      ),
    );
    if (picked == null || !mounted) return;
    final db = ref.read(firestoreProvider);
    await db.collection('users').doc(uid).set({'color': picked.toARGB32()}, SetOptions(merge: true));
    ref.invalidate(currentMemberProvider);
  }

  // Secondary avatar options (color, remove photo) go through a dialog —
  // that's fine for them since they don't need a native file picker.
  // Uploading a photo does NOT go through this dialog: browsers only
  // honor a file <input>.click() as a genuine user gesture when it
  // happens with no `await` gaps back to the original tap, and a
  // showDialog round-trip (itself async, resolving on a later frame)
  // breaks that chain — the picker would silently no-op. So the camera
  // button below calls _uploadPhoto directly instead.
  Future<void> _avatarOptionsMenu(String uid, Color currentColor, bool hasPhoto) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Avatar options'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop('color'),
            child: const Text('Pick a colour'),
          ),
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
        await ref.read(firestoreProvider).collection('users').doc(uid).update({'photoBase64': FieldValue.delete()});
    }
  }

  Future<void> _uploadPhoto(String uid) async {
    XFile? file;
    try {
      file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open the photo picker: $e')));
      }
      return;
    }
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That file could not be read as an image.')),
        );
      }
      return;
    }

    // Downscale to a small square-ish thumbnail — this is stored inline
    // on the user doc (no Firebase Storage, which now requires the paid
    // Blaze plan even for free-tier usage), so it needs to stay well
    // under Firestore's 1 MiB document limit regardless of the source
    // photo's size.
    final longestSide = decoded.width > decoded.height ? decoded.width : decoded.height;
    final resized = longestSide > 256
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height ? 256 : null,
            height: decoded.height > decoded.width ? 256 : null,
          )
        : decoded;

    var quality = 82;
    var jpg = img.encodeJpg(resized, quality: quality);
    while (jpg.length > _maxPhotoBytes && quality > 25) {
      quality -= 15;
      jpg = img.encodeJpg(resized, quality: quality);
    }
    if (jpg.length > _maxPhotoBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That photo is too large even after compression — try a different one.')),
        );
      }
      return;
    }

    await ref.read(firestoreProvider).collection('users').doc(uid).set(
      {'photoBase64': base64Encode(jpg)},
      SetOptions(merge: true),
    );
  }

  Future<void> _editUsername(String uid, String? currentUsername) async {
    final controller = TextEditingController(text: currentUsername ?? '');
    final newUsername = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose a username'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            prefixText: '@',
            hintText: 'letters, numbers, underscore',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newUsername == null || newUsername.isEmpty || !mounted) return;

    // A light client-side cooldown against rapid-fire claim attempts —
    // the real race-safety guarantee is the `create`-only Firestore rule,
    // this just blunts someone scripting a tight retry loop against it.
    final now = DateTime.now();
    if (_lastUsernameAttempt != null && now.difference(_lastUsernameAttempt!) < const Duration(seconds: 3)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Slow down a moment before trying another username.')),
      );
      return;
    }
    _lastUsernameAttempt = now;

    final error = await claimUsername(ref.read(firestoreProvider), uid, newUsername, previousUsername: currentUsername);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Username set to @${newUsername.toLowerCase()}')),
    );
  }

  Future<void> _linkGoogle() async {
    final auth = ref.read(firebaseAuthProvider);
    try {
      await auth.currentUser!.linkWithPopup(GoogleAuthProvider());
      if (mounted) {
        ref.invalidate(currentMemberProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account linked — you can now sign in with Google.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final message = e.code == 'credential-already-in-use'
          ? 'That Google account is already linked to a different FlowBoard account.'
          : friendlyAuthErrorMessage(e);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final member = ref.watch(currentMemberProvider);
    final themeMode = ref.watch(themeModeProvider);
    final user = ref.read(firebaseAuthProvider).currentUser;
    final pad = shellPagePadding(context);

    return AppShell(
      active: ShellTab.profile,
      body: member.when(
        data: (me) {
          final db = ref.watch(firestoreProvider);
          return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: db.collection('users').doc(me.id).snapshots(),
            builder: (context, snap) {
              final bio = snap.data?.data()?['bio'] as String? ?? '';
              final photoBase64 = snap.data?.data()?['photoBase64'] as String?;
              final hasPhoto = photoBase64 != null && photoBase64.isNotEmpty;
              final username = snap.data?.data()?['username'] as String?;
              if (!_bioLoaded && snap.hasData) {
                _bioController.text = bio;
                _bioLoaded = true;
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: [
                  ShellPageHeader(
                    title: 'Profile',
                    actions: [
                      IconButton(
                        onPressed: () => _avatarOptionsMenu(me.id, me.color, hasPhoto),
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
                            _Identity(
                              avatar: MemberAvatar(member: me, size: 88),
                              name: me.name,
                              username: username,
                              email: user?.email ?? 'Guest account',
                              onUploadPhoto: () => _uploadPhoto(me.id),
                              onEditName: () => _editName(me.id, me.name),
                              onEditUsername: () => _editUsername(me.id, username),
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
                              const GridSectionHeader(title: 'Account'),
                              const SizedBox(height: 12),
                              Text(
                                'You are using a guest account. Link Google to keep this profile and its boards.',
                                style: AppTextStyles.body(color: c.muted),
                              ),
                              const SizedBox(height: 12),
                              LineButton(
                                label: 'Link Google account',
                                leading: const GoogleIcon(),
                                expand: true,
                                height: 48,
                                onPressed: _linkGoogle,
                              ),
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
                                onPressed: () async {
                                  ref.read(currentMemberStateProvider.notifier).state = null;
                                  await ref.read(firebaseAuthProvider).signOut();
                                  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
                                },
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
          );
        },
        loading: () => Center(child: CircularProgressIndicator(color: c.ink)),
        error: (e, _) => Center(child: Text('$e', style: AppTextStyles.body(color: c.overdue))),
      ),
    );
  }
}

/// Avatar with the upload button, name, @username and email.
class _Identity extends StatelessWidget {
  final Widget avatar;
  final String name;
  final String? username;
  final String email;
  final VoidCallback onUploadPhoto;
  final VoidCallback onEditName;
  final VoidCallback onEditUsername;
  const _Identity({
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
            Positioned(
              right: -4,
              bottom: -4,
              child: Tooltip(
                message: 'Upload photo',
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
                child: Text(name, style: AppTextStyles.title(color: c.ink)),
              ),
              const SizedBox(height: 2),
              InkWell(
                onTap: onEditUsername,
                borderRadius: BorderRadius.circular(AppRadii.tag),
                child: Text(
                  hasUsername ? '@$username' : 'Set a username',
                  style: AppTextStyles.bodyStrong(color: c.ink).copyWith(
                    decoration: hasUsername ? null : TextDecoration.underline,
                    decorationColor: c.ink,
                  ),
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
