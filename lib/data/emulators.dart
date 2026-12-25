import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Whether this build uses the Firebase emulators on this computer instead of
/// the live project:
///
///     flutter run -d chrome --dart-define=FLOWBOARD_EMULATOR=true
///
/// Web only. `tool/build_web.dart` refuses it, so it can't be released.
const useEmulators = bool.fromEnvironment('FLOWBOARD_EMULATOR');

/// A project that exists nowhere else: Firebase treats ids that start with
/// `demo-` as offline only, so nothing can reach the live one by mistake.
const emulatorOptions = FirebaseOptions(
  apiKey: 'demo',
  appId: '1:1:web:1',
  messagingSenderId: '1',
  projectId: 'demo-flowboard',
  authDomain: 'demo-flowboard.firebaseapp.com',
);

/// Call it right after `Firebase.initializeApp`. The ports are in firebase.json.
Future<void> connectToEmulators() async {
  await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);
  FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
}
