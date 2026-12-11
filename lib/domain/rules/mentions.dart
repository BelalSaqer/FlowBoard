// The lookbehind keeps email addresses out: "ahmed@company.com" doesn't
// mention @company.
final _mention = RegExp('(?<![a-zA-Z0-9])@([a-z0-9_]{3,20})', caseSensitive: false);

/// The usernames mentioned in [text] as `@name`, lower-cased, each once.
Set<String> mentionedUsernames(String text) => {
  for (final match in _mention.allMatches(text)) match.group(1)!.toLowerCase(),
};
