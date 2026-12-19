import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_layers.dart';

void main() {
  void allowed(String path, String import) => expect(layerViolations(path, "import '$import';"), isEmpty);
  void refused(String path, String import) =>
      expect(layerViolations(path, "import '$import';"), [startsWith('lib/$path imports $import')]);

  test('UI may not touch Firebase or the data layer', () {
    refused('screens/profile_screen.dart', 'package:cloud_firestore/cloud_firestore.dart');
    refused('screens/profile_screen.dart', 'package:firebase_auth/firebase_auth.dart');
    refused('widgets/board/board_header.dart', '../../data/repositories/board_repository.dart');
    allowed('screens/profile_screen.dart', '../providers/profile_provider.dart');
    allowed('widgets/board/board_header.dart', '../../domain/models/board.dart');
  });

  test('providers see repository interfaces, not what is behind them', () {
    refused('providers/boards_provider.dart', 'package:cloud_firestore/cloud_firestore.dart');
    refused('providers/boards_provider.dart', '../data/repositories/firestore_board_repository.dart');
    refused('providers/boards_provider.dart', '../data/firestore/mappers.dart');
    refused('providers/boards_provider.dart', '../screens/auth_gate.dart');
    allowed('providers/boards_provider.dart', '../data/repositories/board_repository.dart');
    allowed('providers/boards_provider.dart', '../data/repositories/repository_providers.dart');
  });

  test('domain depends on nothing above it', () {
    refused('domain/models/board.dart', 'package:material_ui/material_ui.dart');
    refused('domain/models/board.dart', '../../providers/boards_provider.dart');
    allowed('domain/models/board.dart', 'member.dart');
    allowed('domain/models/board.dart', 'dart:ui');
  });

  test('only the UI may use translated texts', () {
    allowed('screens/profile_screen.dart', '../l10n/l10n.dart');
    refused('domain/failures.dart', '../l10n/l10n.dart');
    refused('data/firestore/guard.dart', '../../l10n/l10n.dart');
    refused('providers/sign_in_provider.dart', '../l10n/l10n.dart');
    refused('platform/photo_picker.dart', '../l10n/l10n.dart');
    allowed('l10n/l10n.dart', '../domain/failures.dart');
    allowed('l10n/l10n.dart', 'app_localizations.dart');
    refused('l10n/l10n.dart', '../providers/boards_provider.dart');
    refused('l10n/l10n.dart', '../theme/app_colors.dart');
  });

  test('data knows nothing of providers or UI', () {
    refused('data/firestore/mappers.dart', '../../theme/app_colors.dart');
    allowed('data/firestore/mappers.dart', 'package:cloud_firestore/cloud_firestore.dart');
  });

  test('imports of this package by name and exports are checked too', () {
    refused('widgets/a.dart', 'package:flowboard/data/firestore/mappers.dart');
    expect(layerViolations('widgets/a.dart', "export '../data/firestore/guard.dart';"), hasLength(1));
  });

  test('main.dart wires everything together, so it may import anything', () {
    allowed('main.dart', 'package:firebase_core/firebase_core.dart');
  });

  test('a new folder needs a rule before anything may live in it', () {
    expect(layerViolations('services/gemini.dart', ''), hasLength(1));
  });
}
