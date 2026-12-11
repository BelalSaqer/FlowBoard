import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/grid_controls.dart';
import '../widgets/onboarding_illustrations.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _OnboardingPageData(
      title: 'Organize visually',
      body: 'Columns, cards and priorities that read at a glance. Drag work across the board as it moves.',
    ),
    _OnboardingPageData(
      title: 'Work together, live',
      body: 'See who is on the board, where their cursor is, and what changed the moment it happens.',
    ),
    _OnboardingPageData(
      title: 'Let AI break it down',
      body: 'Turn a vague card into a concrete checklist. Accept the subtasks you want, edit the rest.',
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pages.length - 1) {
      widget.onDone();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isLast = _page == _pages.length - 1;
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
                  padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
                  child: Row(
                    children: [
                      Text('FlowBoard', style: AppTextStyles.wordmark(color: c.ink)),
                      const Spacer(),
                      TextButton(
                        onPressed: widget.onDone,
                        style: TextButton.styleFrom(foregroundColor: c.ink, textStyle: AppTextStyles.bodyStrong()),
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [
                      _OnboardingPage(data: _pages[0], illustration: const OrganizeIllustration()),
                      _OnboardingPage(data: _pages[1], illustration: const CollabIllustration()),
                      _OnboardingPage(data: _pages[2], illustration: const AiIllustration()),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Row(
                    children: [
                      Semantics(
                        label: 'Page ${_page + 1} of ${_pages.length}',
                        excludeSemantics: true,
                        child: Row(
                          children: [
                            for (var i = 0; i < _pages.length; i++)
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.only(right: 6),
                                width: i == _page ? 24 : 8,
                                height: 4,
                                color: i == _page ? c.ink : c.line,
                              ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      SignalButton(label: isLast ? 'Get started' : 'Next', height: 48, onPressed: _next),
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

class _OnboardingPageData {
  final String title;
  final String body;
  const _OnboardingPageData({required this.title, required this.body});
}

class _OnboardingPage extends StatelessWidget {
  final _OnboardingPageData data;
  final Widget illustration;
  const _OnboardingPage({required this.data, required this.illustration});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final title = Text(
      data.title,
      style: AppTextStyles.display(color: c.ink).copyWith(fontSize: 36, letterSpacing: -0.8),
    );
    final body = Text(data.body, style: AppTextStyles.bodyLarge(color: c.muted));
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
