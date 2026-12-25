import 'dart:ui' show Color;

import 'rules/start_language.dart';
import 'stored_colors.dart';

/// Who a guest is on their own demo boards.
const ({String name, String initials, Color color}) guestPersona = (
  name: 'Belal Saqer',
  initials: 'BS',
  color: StoredColors.primary,
);

/// What a guest is called who comes through an invite link. The board they
/// join has the persona on it already if another guest invited them.
String invitedGuestName(AppLanguage language) => switch (language) {
  AppLanguage.english => 'Guest',
  AppLanguage.arabic => 'ضيف',
};

/// Whether [name] is one that the app gave a guest, not one they chose.
bool isGivenGuestName(String name) =>
    name == guestPersona.name || AppLanguage.values.any((language) => invitedGuestName(language) == name);

const _demoPrefix = 'demo-';

/// The member id of one of the teammates on the demo boards. Nobody can sign
/// in as one: the ids Firebase gives people have no hyphen.
String demoPersonId(String id) => '$_demoPrefix$id';

/// Whether [memberId] is a teammate on the demo boards. They have no inbox.
bool isDemoPerson(String memberId) => memberId.startsWith(_demoPrefix);
