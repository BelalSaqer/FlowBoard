import 'dart:ui' show Color;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../domain/models/activity_entry.dart';
import '../../domain/models/board.dart';
import '../../domain/models/board_column.dart';
import '../../domain/models/comment.dart';
import '../../domain/models/member.dart';
import '../../domain/models/new_task.dart';
import '../../domain/models/notification_entry.dart';
import '../../domain/models/presence_entry.dart';
import '../../domain/models/priority.dart';
import '../../domain/models/subtask.dart';
import '../../domain/models/task_card.dart';
import '../../domain/models/task_doc.dart';
import '../../domain/models/user_profile.dart';

// How models are stored in Firestore. Nothing outside data/ knows these field
// names. Reading is forgiving where an old or hand-edited document could
// otherwise stop a whole list from loading.

typedef JsonMap = Map<String, dynamic>;

/// A nested map, which Firestore may hand over with looser key types.
JsonMap _map(Object? value) => Map<String, dynamic>.from(value! as Map);

/// Reads every document in [snap]. One that can't be read is logged and left
/// out: anyone may write to someone's inbox, or to a demo board, and one broken
/// document must not take the rest of the list with it.
List<T> readEach<T>(QuerySnapshot<JsonMap> snap, T Function(QueryDocumentSnapshot<JsonMap>) read) {
  final items = <T>[];
  for (final doc in snap.docs) {
    try {
      items.add(read(doc));
    } on Object catch (e) {
      debugPrint('Skipped ${doc.reference.path}, which could not be read: $e');
    }
  }
  return items;
}

List<T> _list<T>(Object? value, T Function(Object?) read) => [
  for (final item in (value as List<dynamic>? ?? const [])) read(item),
];

/// The fields that go with every change to a task: who made it, and when.
JsonMap changedBy(Member by) => {'updatedAt': FieldValue.serverTimestamp(), 'updatedBy': memberToMap(by)};

JsonMap memberToMap(Member m) => {'id': m.id, 'name': m.name, 'initials': m.initials, 'color': m.color.toARGB32()};

Member memberFromMap(JsonMap map) => Member(
  id: map['id'] as String,
  name: map['name'] as String,
  initials: map['initials'] as String,
  color: Color(map['color'] as int),
);

Board boardFromDoc(DocumentSnapshot<JsonMap> doc) {
  final data = doc.data()!;
  final members = _list(data['members'], (v) => memberFromMap(_map(v)));
  return Board(
    id: doc.id,
    name: data['name'] as String,
    color: Color(data['color'] as int? ?? 0xFF6C5CE7),
    members: members,
    updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    // Seeded boards predate the ownerId field; fall back to the first
    // member so older docs still resolve an owner.
    ownerId: data['ownerId'] as String? ?? (members.isNotEmpty ? members.first.id : ''),
    roles: {for (final entry in (data['roles'] as JsonMap? ?? {}).entries) entry.key: entry.value as String},
    linkJoinEnabled: data['linkJoinEnabled'] as bool? ?? false,
  );
}

JsonMap boardToMap(Board b) => {
  'name': b.name,
  'color': b.color.toARGB32(),
  'members': [for (final m in b.members) memberToMap(m)],
  // Denormalized alongside `members` purely so security rules can check
  // membership cheaply (`uid in memberIds`) without decoding the member
  // map list.
  'memberIds': [for (final m in b.members) m.id],
  'ownerId': b.ownerId,
  'roles': b.roles,
  'updatedAt': FieldValue.serverTimestamp(),
};

List<SubTask> subtasksFrom(JsonMap taskData) => _list(taskData['subtasks'], (v) => subtaskFromMap(_map(v)));

JsonMap subtaskToMap(SubTask s) => {'id': s.id, 'text': s.text, 'done': s.done};

SubTask subtaskFromMap(JsonMap map) =>
    SubTask(id: map['id'] as String, text: map['text'] as String, done: map['done'] as bool? ?? false);

JsonMap commentToMap(TaskComment c) => {
  'id': c.id,
  'author': memberToMap(c.author),
  'time': Timestamp.fromDate(c.time),
  'body': c.body,
};

TaskComment commentFromMap(JsonMap map) => TaskComment(
  id: map['id'] as String,
  author: memberFromMap(_map(map['author'])),
  time: (map['time'] as Timestamp).toDate(),
  body: map['body'] as String,
);

JsonMap activityToMap(ActivityEntry a) => {
  'id': a.id,
  'text': a.text,
  'time': Timestamp.fromDate(a.time),
  'dotColor': a.dotColor.toARGB32(),
};

ActivityEntry activityFromMap(JsonMap map) => ActivityEntry(
  id: map['id'] as String,
  text: map['text'] as String,
  time: (map['time'] as Timestamp).toDate(),
  dotColor: Color(map['dotColor'] as int),
);

// An unknown column or priority (a hand-edited document, or a newer version of
// the app) falls back to a default. Throwing would keep the whole board from
// loading, for everyone looking at it.
BoardColumnId columnFromString(String s) => BoardColumnId.values.firstWhere(
  (c) => c.name == s,
  orElse: () {
    debugPrint('columnFromString: unrecognized column "$s" — defaulting to todo');
    return BoardColumnId.todo;
  },
);

Priority priorityFromString(String s) => Priority.values.firstWhere(
  (p) => p.name == s,
  orElse: () {
    debugPrint('priorityFromString: unrecognized priority "$s" — defaulting to medium');
    return Priority.medium;
  },
);

TaskDoc taskDocFromDoc(DocumentSnapshot<JsonMap> doc) {
  final data = doc.data()!;
  final task = TaskCard(
    id: doc.id,
    title: data['title'] as String,
    description: data['description'] as String? ?? '',
    priority: priorityFromString(data['priority'] as String),
    assignee: memberFromMap(_map(data['assignee'])),
    dueDate: (data['dueDate'] as Timestamp?)?.toDate(),
    column: columnFromString(data['column'] as String),
    subtasks: subtasksFrom(data),
    comments: _list(data['comments'], (v) => commentFromMap(_map(v))),
    activity: _list(data['activity'], (v) => activityFromMap(_map(v))),
    labels: _list(data['labels'], (v) => v! as String),
    attachments: _list(data['attachments'], (v) => v! as String),
  );
  return TaskDoc(
    task: task,
    order: (data['order'] as num?)?.toDouble() ?? 0,
    updatedBy: data['updatedBy'] != null ? memberFromMap(_map(data['updatedBy'])) : null,
    updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
  );
}

JsonMap newTaskToMap(NewTask t) => {
  'title': t.title,
  'description': t.description,
  'priority': t.priority.name,
  'assignee': memberToMap(t.assignee),
  'dueDate': t.dueDate == null ? null : Timestamp.fromDate(t.dueDate!),
  'column': t.column.name,
  'order': t.order,
  'subtasks': <JsonMap>[],
  'comments': <JsonMap>[],
  'activity': [activityToMap(t.activity)],
  'labels': t.labels,
  ...changedBy(t.createdBy),
};

JsonMap taskToSeedMap(TaskCard t, double order) => {
  'title': t.title,
  'description': t.description,
  'priority': t.priority.name,
  'assignee': memberToMap(t.assignee),
  'dueDate': t.dueDate != null ? Timestamp.fromDate(t.dueDate!) : null,
  'column': t.column.name,
  'order': order,
  'subtasks': [for (final s in t.subtasks) subtaskToMap(s)],
  'comments': [for (final c in t.comments) commentToMap(c)],
  'activity': [for (final a in t.activity) activityToMap(a)],
  'labels': t.labels,
  'attachments': t.attachments,
  'updatedAt': FieldValue.serverTimestamp(),
  'updatedBy': null,
};

NotificationEntry notificationFromDoc(DocumentSnapshot<JsonMap> doc) {
  final data = doc.data()!;
  return NotificationEntry(
    id: doc.id,
    type: NotificationType.values.firstWhere((t) => t.name == data['type']),
    actor: memberFromMap(_map(data['actor'])),
    taskTitle: data['taskTitle'] as String,
    boardId: data['boardId'] as String,
    taskId: data['taskId'] as String,
    read: data['read'] as bool? ?? false,
    createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );
}

PresenceEntry presenceFromMap(JsonMap map) =>
    PresenceEntry(member: memberFromMap(map), lastActiveAt: (map['lastActiveAt'] as Timestamp?)?.toDate());

/// [map] is null for someone without a profile document.
UserProfile profileFromMap(JsonMap? map) => UserProfile(
  bio: map?['bio'] as String? ?? '',
  photoBase64: map?['photoBase64'] as String?,
  username: map?['username'] as String?,
);
