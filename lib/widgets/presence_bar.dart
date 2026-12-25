import 'package:material_ui/material_ui.dart';

import '../domain/models/member.dart';
import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// "👁 2 viewing  Rae Kim, Belal Saqer": who has the board open right now.
///
/// [short] uses first names ("Rae, Belal"), for the phone app bar.
class PresenceLine extends StatelessWidget {
  final List<Member> viewers;
  final bool short;
  final double fontSize;

  const PresenceLine({super.key, required this.viewers, this.short = false, this.fontSize = 14});

  @override
  Widget build(BuildContext context) {
    if (viewers.isEmpty) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final names = presenceNames(context.l10n, viewers, short: short);
    return Semantics(
      label: context.l10n.viewingSemantics(viewers.length, names),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.visibility_outlined, size: fontSize + 5, color: c.ink),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(
                text: context.l10n.viewingCount(viewers.length),
                style: AppTextStyles.bodyStrong(color: c.ink).copyWith(fontSize: fontSize),
                children: [
                  TextSpan(
                    text: '  $names',
                    style: AppTextStyles.body(color: c.muted).copyWith(fontSize: fontSize),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// "Rae Kim, Belal Saqer" (or first names), with "+N" past three people.
String presenceNames(AppLocalizations l10n, List<Member> viewers, {bool short = false}) {
  String name(Member m) => short ? m.name.split(' ').first : m.name;
  if (viewers.length <= 3) return viewers.map(name).join(l10n.listSeparator);
  return l10n.namesMore(viewers.take(2).map(name).join(l10n.listSeparator), viewers.length - 2);
}
