import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/grid_controls.dart';
import '../widgets/language_switch.dart';
import '../widgets/onboarding_illustrations.dart';
import '../widgets/wordmark.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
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

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l10n = context.l10n;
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
      _OnboardingPage(
        title: l10n.onboardingStepsTitle,
        body: l10n.onboardingStepsBody,
        illustration: const StepsIllustration(),
      ),
    ];
    final isLast = _page == _pageCount - 1;
    final size = MediaQuery.sizeOf(context);
    final sideways = size.width > size.height && size.height < 500;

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
                      const Wordmark(),
                      const Spacer(),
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
                  child: Row(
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
                      const Spacer(),
                      SignalButton(label: isLast ? l10n.getStarted : l10n.next, height: 48, onPressed: _next),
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
    final title = Text(this.title, style: AppTextStyles.display(color: c.ink, fontSize: 36, letterSpacing: -0.8));
    final body = Text(this.body, style: AppTextStyles.bodyLarge(color: c.muted));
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
                    child: SizedBox(width: 300, height: 240, child: Center(child: illustration)),
                  ),
                ),
                const SizedBox(width: 32),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [title, const SizedBox(height: 10), body],
                  ),
                ),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(flex: 2),
              SizedBox(height: 240, child: Center(child: illustration)),
              const Spacer(flex: 2),
              title,
              const SizedBox(height: 10),
              body,
              const Spacer(),
            ],
          ),
        );
      },
    );
  }
}
