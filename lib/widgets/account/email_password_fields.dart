import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../underlined_link.dart';

/// An email address and a password, for signing in or for a new account.
class EmailPasswordFields extends StatefulWidget {
  final TextEditingController email;
  final TextEditingController password;
  final bool newAccount;

  /// Shows "Forgot password?" when given.
  final ({VoidCallback? onTap})? forgot;
  final VoidCallback? onSubmitted;
  const EmailPasswordFields({
    super.key,
    required this.email,
    required this.password,
    this.newAccount = false,
    this.forgot,
    this.onSubmitted,
  });

  @override
  State<EmailPasswordFields> createState() => _EmailPasswordFieldsState();
}

class _EmailPasswordFieldsState extends State<EmailPasswordFields> {
  bool _showPassword = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final label = AppTextStyles.smallStrong(color: c.ink).copyWith(fontSize: 13.5);
    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.email, style: label),
          const SizedBox(height: 6),
          TextField(
            controller: widget.email,
            textDirection: TextDirection.ltr,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            style: AppTextStyles.bodyLarge(color: c.ink),
            decoration: const InputDecoration(hintText: 'you@company.com', hintTextDirection: TextDirection.ltr),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(context.l10n.password, style: label),
              if (widget.forgot case final forgot?)
                UnderlinedLink(label: context.l10n.forgotPassword, onTap: forgot.onTap),
            ],
          ),
          const SizedBox(height: 6),
          TextField(
            controller: widget.password,
            textDirection: TextDirection.ltr,
            obscureText: !_showPassword,
            autofillHints: [widget.newAccount ? AutofillHints.newPassword : AutofillHints.password],
            style: AppTextStyles.bodyLarge(color: c.ink),
            onSubmitted: (_) => widget.onSubmitted?.call(),
            decoration: InputDecoration(
              suffixIcon: IconButton(
                tooltip: _showPassword ? context.l10n.hidePassword : context.l10n.showPassword,
                onPressed: () => setState(() => _showPassword = !_showPassword),
                icon: Icon(
                  _showPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                  color: c.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
