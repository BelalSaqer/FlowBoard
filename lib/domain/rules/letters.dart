final _letter = RegExp(r'\p{L}', unicode: true);
final _arabicLetter = RegExp('[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]');

/// Hebrew, Arabic and their neighbours, and the older shapes of Arabic letters.
final _rtlLetter = RegExp('[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFF]');

/// Whether [text] reads from right to left, judged by its first letter; null
/// when it has no letters.
bool? readsRightToLeft(String text) {
  final first = _letter.stringMatch(text);
  return first == null ? null : _rtlLetter.hasMatch(first);
}

bool hasLetters(String text) => _letter.hasMatch(text);

bool hasArabicLetters(String text) => _arabicLetter.hasMatch(text);
