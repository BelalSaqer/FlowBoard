import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../google_on_android.dart';
import 'auth_repository.dart';
import 'board_repository.dart';
import 'comment_repository.dart';
import 'demo_copy_repository.dart';
import 'device_preferences_repository.dart';
import 'firebase_auth_repository.dart';
import 'firestore_board_repository.dart';
import 'firestore_comment_repository.dart';
import 'firestore_demo_copy_repository.dart';
import 'firestore_notification_repository.dart';
import 'firestore_presence_repository.dart';
import 'firestore_profile_repository.dart';
import 'firestore_task_repository.dart';
import 'notification_repository.dart';
import 'preferences_repository.dart';
import 'presence_repository.dart';
import 'profile_repository.dart';
import 'subtask_suggester.dart';
import 'task_repository.dart';
import 'worker_subtask_suggester.dart';

// The one place where each repository interface gets its implementation.
// Everything above the data layer asks for the interface. Tests replace either
// a repository, or Firestore and Auth underneath all of them.

final firestoreProvider = Provider<FirebaseFirestore>((ref) => FirebaseFirestore.instance);

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

final googleAccountPickerProvider = Provider<GoogleAccountPicker?>((ref) => deviceGoogleAccounts);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    ref.watch(firebaseAuthProvider),
    pickGoogleAccount: ref.watch(googleAccountPickerProvider),
  ),
);

final boardRepositoryProvider = Provider<BoardRepository>(
  (ref) => FirestoreBoardRepository(ref.watch(firestoreProvider)),
);

final demoCopyRepositoryProvider = Provider<DemoCopyRepository>(
  (ref) => FirestoreDemoCopyRepository(ref.watch(firestoreProvider)),
);

final taskRepositoryProvider = Provider<TaskRepository>((ref) => FirestoreTaskRepository(ref.watch(firestoreProvider)));

final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => FirestoreCommentRepository(ref.watch(firestoreProvider)),
);

final presenceRepositoryProvider = Provider<PresenceRepository>(
  (ref) => FirestorePresenceRepository(ref.watch(firestoreProvider)),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => FirestoreNotificationRepository(ref.watch(firestoreProvider)),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FirestoreProfileRepository(ref.watch(firestoreProvider)),
);

final subtaskSuggesterProvider = Provider<SubtaskSuggester>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return WorkerSubtaskSuggester(client, ref.watch(firebaseAuthProvider));
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) => DevicePreferencesRepository());
