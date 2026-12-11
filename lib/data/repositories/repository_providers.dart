import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device_preferences_repository.dart';
import 'preferences_repository.dart';

// The one place where each repository interface gets its implementation.

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) => DevicePreferencesRepository());
