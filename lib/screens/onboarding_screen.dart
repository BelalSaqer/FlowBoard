import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../providers/sign_in_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/error_line.dart';
import '../widgets/grid_controls.dart';
import '../widgets/language_switch.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/shell/page_header.dart';
import '../widgets/wordmark.dart';

/// The welcome pages. Every one of them has a way straight to the demo boards.
class OnboardingScreen extends ConsumerStatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pageCount = 3;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pageCount - 1) {
      widget.onDone();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  Future<void> _asGuest() async {
    final signedIn = await ref.read(signInProvider.notifier).asGuest();
    if (signedIn && mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l10n = context.l10n;
    final SignInState(:busy, :error) = ref.watch(signInProvider);
    final pages = [
      _OnboardingPage(
        title: l10n.onboardingOrganizeTitle,
        body: l10n.onboardingOrganizeBody,
        illustration: const OrganizeIllustration(),
      ),
      _OnboardingPage(
        title: l10n.onboardingLiveTitle,
        body: l10n.onboardingLiveBody,
        illustration: const CollabIllustration(),
      ),
      _OnboardingPage(title: l10n.onboardingAiTitle, body: l10n.onboardingAiBody, illustration: const AiIllustration()),
    ];
    final isLast = _page == _pageCount - 1;
    final size = MediaQuery.sizeOf(context);
    final sideways = size.width > size.height && size.height < 500;
    final asGuest = LineButton(
      label: l10n.continueAsGuest,
      height: 48,
      expand: !sideways,
      busy: busy,
      onPressed: _asGuest,
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: sideways ? 800 : 560),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 12, 0),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: ShrinkToFit(child: Wordmark()),
                        ),
                      ),
                      const LanguageSwitch(),
                      TextButton(
                        onPressed: widget.onDone,
                        style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: AppTextStyles.bodyStrong()),
                        child: Text(context.l10n.skip),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: pages,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    children: [
                      if (error != null) ...[ErrorLine(l10n.messageText(error)), const SizedBox(height: 12)],
                      Row(
                        children: [
                          Semantics(
                            label: l10n.pageOf(_page + 1, _pageCount),
                            excludeSemantics: true,
                            child: Row(
                              children: [
                                for (var i = 0; i < _pageCount; i++)
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    margin: const EdgeInsetsDirectional.only(end: 6),
                                    width: i == _page ? 24 : 8,
                                    height: 4,
                                    color: i == _page ? c.ink : c.line,
                                  ),
                              ],
                            ),
                          ),
                          if (sideways) const SizedBox(width: 12) else const Spacer(),
                          if (sideways) ...[Flexible(child: asGuest), const SizedBox(width: 12)],
                          SignalButton(label: isLast ? l10n.getStarted : l10n.next, height: 48, onPressed: _next),
                        ],
                      ),
                      if (!sideways) ...[const SizedBox(height: 12), asGuest],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final String title;
  final String body;
  final Widget illustration;
  const _OnboardingPage({required this.title, required this.body, required this.illustration});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final title = PageTitleScale(
      child: Text(this.title, style: AppTextStyles.display(color: c.ink, fontSize: 36, letterSpacing: -0.8)),
    );
    final body = Text(this.body, style: AppTextStyles.bodyLarge(color: c.muted));
    // Its text is part of the picture, so it doesn't grow with the rest.
    final picture = MediaQuery.withNoTextScaling(child: illustration);
    return LayoutBuilder(
      builder: (context, box) {
        // A phone held sideways is too short to stack the illustration over
        // the text, so they sit side by side.
        if (box.maxHeight < 400 && box.maxWidth > box.maxHeight) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(width: 300, height: 240, child: Center(child: picture)),
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: _ScrollsIfLow(
                    height: box.maxHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [title, const SizedBox(height: 10), body],
                    ),
                  ),
                ),
              ],
            ),
          );
        }
        // On the smallest phones the picture gives way to the text.
        final pictureHeight = math.min(240.0, math.max(100.0, box.maxHeight - 200));
        return _ScrollsIfLow(
          height: box.maxHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(flex: 2),
                SizedBox(
                  height: pictureHeight,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SizedBox(width: 300, child: picture),
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                title,
                const SizedBox(height: 10),
                body,
                const Spacer(),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Fills [height], and scrolls when its content needs more, as large text does.
class _ScrollsIfLow extends StatelessWidget {
  final double height;
  final Widget child;
  const _ScrollsIfLow({required this.height, required this.child});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: IntrinsicHeight(child: child),
    ),
  );
}
