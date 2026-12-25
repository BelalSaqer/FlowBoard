import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/failures.dart';
import '../l10n/l10n.dart';
import '../platform/deep_link.dart';
import '../providers/board_members_provider.dart';
import '../providers/session_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_keys.dart';
import '../widgets/grid_controls.dart';
import 'board_detail_screen.dart';
import 'boards_list_screen.dart';
import 'sign_in_screen.dart';
import 'splash_screen.dart';

/// Routes between the sign-in screen and the app based on real Firebase
/// Auth state, then resolves the signed-in user's profile before
/// entering the boards list.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    // The session can also end elsewhere, for example in another tab. Screens
    // above this one would hide the sign-in screen.
    ref.listen(authStateProvider, (before, now) {
      if (before?.value != null && now is AsyncData && now.value == null) {
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });

    return authState.when(
      data: (user) => user == null ? const SignInScreen() : const _ProfileGate(),
      loading: () => const SplashScreen(),
      error: (err, _) => _ErrorScreen(error: err, onRetry: () => ref.invalidate(authStateProvider)),
    );
  }
}

class _ProfileGate extends ConsumerStatefulWidget {
  const _ProfileGate();

  @override
  ConsumerState<_ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends ConsumerState<_ProfileGate> {
  @override
  void initState() {
    super.initState();
    waitingInvite.addListener(_openInvite);
  }

  @override
  void dispose() {
    waitingInvite.removeListener(_openInvite);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final member = ref.watch(currentMemberProvider);

    return member.when(
      // A guest who becomes an account is read again; their boards stay
      // meanwhile. Someone else's never do: signing out clears the value.
      skipLoadingOnReload: member.value != null,
      data: (me) {
        // Null while they are signing out. The boards screen stays until then.
        if (me != null && waitingInvite.value != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _openInvite());
        }
        return const BoardsListScreen();
      },
      loading: () => const SplashScreen(),
      error: (err, _) => _ErrorScreen(error: err, onRetry: () => ref.invalidate(currentMemberProvider)),
    );
  }

  /// Joins the board of an invite link and opens it. A link that comes before
  /// anyone is signed in waits until then.
  ///
  /// Uses the app's navigator and messenger, not a BuildContext: by the time
  /// Firestore answers, this widget may be gone.
  Future<void> _openInvite() async {
    if (!mounted || ref.read(currentMemberProvider).value == null) return;
    final boardId = takeWaitingInvite();
    if (boardId == null) return;
    try {
      final board = await ref.read(boardMembersProvider).joinByLink(boardId);
      navigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => BoardDetailScreen(board: board)));
    } on AppFailure catch (failure) {
      final messenger = scaffoldMessengerKey.currentState;
      messenger?.showSnackBar(SnackBar(content: Text(messenger.context.l10n.failureText(failure))));
    }
  }
}

class _ErrorScreen extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _ErrorScreen({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_outlined, size: 32, color: c.ink),
                const SizedBox(height: 12),
                Text(context.l10n.firebaseUnreachable, style: AppTextStyles.heading(color: c.ink)),
                const SizedBox(height: 8),
                Text(
                  context.l10n.failureText(error),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.small(color: c.muted),
                ),
                const SizedBox(height: 20),
                SignalButton(label: context.l10n.retry, icon: Icons.refresh, onPressed: onRetry, height: 48),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
