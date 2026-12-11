import 'package:cloud_firestore/cloud_firestore.dart';

/// [data] with the parts that change on every run replaced by markers, so a
/// whole document can be compared: timestamps become `<time>`, generated ids
/// (`a-1699…`, `c-1699…`) become `<a-id>` and `<c-id>`.
Object? stable(Object? data) => switch (data) {
  Timestamp() => '<time>',
  final String s when RegExp(r'^[ac]-\d{10,}').hasMatch(s) => '<${s[0]}-id>',
  final Map<dynamic, dynamic> m => {for (final e in m.entries) e.key as String: stable(e.value)},
  final List<dynamic> l => [for (final v in l) stable(v)],
  _ => data,
};

/// Every document in [collection], in id order, made [stable].
Future<List<Object?>> stableDocs(Query<Map<String, dynamic>> collection) async {
  final snap = await collection.get();
  final docs = [...snap.docs]..sort((a, b) => a.id.compareTo(b.id));
  return [for (final d in docs) stable(d.data())];
}

/// The single document in [collection], made [stable].
Future<Object?> onlyDoc(Query<Map<String, dynamic>> collection) async => (await stableDocs(collection)).single;
