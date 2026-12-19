import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/rules/rich_text_tokens.dart';
import '../theme/app_colors.dart';
import 'content_text.dart';

/// Renders plain text with a minimal, intentionally non-extensible set of
/// inline markers (see [parseRichText] for the exact grammar): `@mention`
/// (highlighted, not resolved — resolving who it actually notifies
/// is up to `taskActionsProvider`), **bold**,
/// *italic*, `code`, and [text](url) links (tappable, opened in a new
/// tab). No editor/toolbar — you type the markers directly, same as a
/// comment field on GitHub or Slack.
class RichTextContent extends StatefulWidget {
  final String text;
  final TextStyle style;
  const RichTextContent({super.key, required this.text, required this.style});

  @override
  State<RichTextContent> createState() => _RichTextContentState();
}

class _RichTextContentState extends State<RichTextContent> {
  late List<RichToken> _tokens;
  TextDirection? _direction;

  /// One per link, by its place in [_tokens].
  final _linkTaps = <int, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(RichTextContent old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) _parse();
  }

  @override
  void dispose() {
    _dropTaps();
    super.dispose();
  }

  void _parse() {
    _dropTaps();
    _tokens = parseRichText(widget.text);
    _direction = contentDirection(widget.text);
    for (final (i, token) in _tokens.indexed) {
      if (token.type == RichTokenType.link) _linkTaps[i] = TapGestureRecognizer()..onTap = () => _open(token.url);
    }
  }

  void _dropTaps() {
    for (final tap in _linkTaps.values) {
      tap.dispose();
    }
    _linkTaps.clear();
  }

  static void _open(String? url) {
    final uri = Uri.tryParse(url ?? '');
    if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return RichText(
      textDirection: _direction,
      textAlign: Directionality.of(context) == TextDirection.rtl ? TextAlign.right : TextAlign.left,
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(style: widget.style, children: [for (final (i, token) in _tokens.indexed) _spanFor(i, token, c)]),
    );
  }

  /// In a right-to-left sentence the "@" of a mention would move to the other
  /// end of the name, and the signs around a link too, unless they are isolated.
  String _isolated(String text, {required bool ltr}) =>
      _direction == TextDirection.rtl ? '${ltr ? '\u2066' : '\u2068'}$text\u2069' : text;

  InlineSpan _spanFor(int i, RichToken token, AppColors c) {
    final style = widget.style;
    switch (token.type) {
      case RichTokenType.plain:
        return TextSpan(text: token.text);
      case RichTokenType.mention:
        return TextSpan(
          text: _isolated(token.text, ltr: true),
          style: style.copyWith(color: c.ink, fontWeight: FontWeight.w600, backgroundColor: c.lane),
        );
      case RichTokenType.bold:
        return TextSpan(
          text: token.text,
          style: style.copyWith(fontWeight: FontWeight.w600),
        );
      case RichTokenType.italic:
        return TextSpan(
          text: token.text,
          style: style.copyWith(fontStyle: FontStyle.italic),
        );
      case RichTokenType.code:
        return TextSpan(
          text: _isolated(token.text, ltr: false),
          style: style.copyWith(backgroundColor: c.lane, color: c.ink),
        );
      case RichTokenType.link:
        return TextSpan(
          text: _isolated(token.text, ltr: false),
          style: style.copyWith(color: c.ink, decoration: TextDecoration.underline, decorationColor: c.ink),
          recognizer: _linkTaps[i],
        );
    }
  }
}
