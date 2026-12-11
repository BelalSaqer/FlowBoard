import 'package:material_ui/material_ui.dart';

import '../domain/models/priority.dart';
import '../domain/stored_colors.dart';
import '../theme/app_colors.dart';
import '../theme/app_metrics.dart';
import '../theme/app_text_styles.dart';
import '../theme/identity_colors.dart';
import '../widgets/grid_controls.dart';
import '../widgets/priority_tag.dart';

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
                      _OnboardingPage(data: _pages[0], illustration: const _OrganizeIllustration()),
                      _OnboardingPage(data: _pages[1], illustration: const _CollabIllustration()),
                      _OnboardingPage(data: _pages[2], illustration: const _AiIllustration()),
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

/// A miniature Grid card: priority tag and a title bar.
class _MiniCard extends StatelessWidget {
  final Priority priority;
  final String title;
  const _MiniCard({required this.priority, required this.title});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PriorityTag(priority: priority, showWord: false),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.smallStrong(color: c.ink),
          ),
        ],
      ),
    );
  }
}

class _OrganizeIllustration extends StatelessWidget {
  const _OrganizeIllustration();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget lane(String label, List<Widget> cards) => Expanded(
      child: Container(
        height: 200,
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        decoration: BoxDecoration(color: c.lane, borderRadius: BorderRadius.circular(AppRadii.card)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.ink, width: 2)),
              ),
              child: Text(label, style: AppTextStyles.column(color: c.ink).copyWith(fontSize: 13)),
            ),
            const SizedBox(height: 8),
            ...cards,
          ],
        ),
      ),
    );
    return SizedBox(
      width: 300,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          lane('To Do', const [
            _MiniCard(priority: Priority.medium, title: 'Copy'),
            _MiniCard(priority: Priority.low, title: 'Offline'),
          ]),
          const SizedBox(width: 8),
          lane('In Progress', const [_MiniCard(priority: Priority.high, title: 'Presence')]),
          const SizedBox(width: 8),
          lane('Done', const []),
        ],
      ),
    );
  }
}

class _CollabIllustration extends StatelessWidget {
  const _CollabIllustration();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return SizedBox(
      width: 300,
      height: 190,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 30,
            top: 34,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(AppRadii.card),
                border: Border.all(color: c.line),
                boxShadow: [BoxShadow(color: c.shadow, blurRadius: 2, offset: const Offset(0, 1))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PriorityTag(priority: Priority.high),
                  const SizedBox(height: 8),
                  Text('Realtime cursor presence', style: AppTextStyles.cardTitle(color: c.ink)),
                ],
              ),
            ),
          ),
          const Positioned(
            right: 0,
            top: 6,
            child: _CursorTag(name: 'Milo', stored: StoredColors.priorityHigh),
          ),
          const Positioned(
            left: 16,
            top: 118,
            child: _CursorTag(name: 'Jun', stored: StoredColors.priorityLow),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: Row(
              children: [
                Icon(Icons.visibility_outlined, size: 19, color: c.ink),
                const SizedBox(width: 6),
                Text('2 viewing', style: AppTextStyles.bodyStrong(color: c.ink)),
                const SizedBox(width: 6),
                Text('Milo, Jun', style: AppTextStyles.body(color: c.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CursorTag extends StatelessWidget {
  final String name;
  final Color stored;
  const _CursorTag({required this.name, required this.stored});

  @override
  Widget build(BuildContext context) {
    final fill = displayColor(stored);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.near_me, size: 18, color: fill),
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(AppRadii.tag)),
          child: Text(name, style: AppTextStyles.caption(color: Colors.white)),
        ),
      ],
    );
  }
}

class _AiIllustration extends StatelessWidget {
  const _AiIllustration();

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const items = [
      'Define the presence payload schema',
      'Interpolate cursor positions client-side',
      'Fade idle viewers',
    ];
    return SizedBox(
      width: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 18, color: c.ink),
              const SizedBox(width: 8),
              Text('Suggested subtasks', style: AppTextStyles.column(color: c.ink)),
              const SizedBox(width: 8),
              Text('1 of 3', style: AppTextStyles.small(color: c.muted)),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: c.line),
          for (var i = 0; i < items.length; i++)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: i == 0 ? c.ink : Colors.transparent,
                      border: Border.all(color: c.ink, width: 2),
                      borderRadius: BorderRadius.circular(AppRadii.tag),
                    ),
                    child: i == 0 ? Icon(Icons.check, size: 14, color: c.canvas) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      items[i],
                      style: AppTextStyles.body(color: i == 0 ? c.muted : c.ink)
                          .copyWith(decoration: i == 0 ? TextDecoration.lineThrough : null),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
