import 'package:material_ui/material_ui.dart';

import '../../domain/stored_colors.dart';

class Persona {
  final String name;
  final String initials;
  final Color color;
  const Persona(this.name, this.initials, this.color);
}

/// The persona a freshly signed-in (anonymous) guest is given. The demo
/// user is always Belal Saqer: profile_provider picks from this pool, and
/// with a single entry that pick is always the same. The teammates on the
/// demo boards keep their own names (see mock_data.dart).
const personaPool = [Persona('Belal Saqer', 'BS', StoredColors.primary)];
