import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show listEquals, mapEquals;

import 'member.dart';

class Board {
  final String id;
  final String name;

  /// The stored identity colour (see `StoredColors`).
  final Color color;
  final List<Member> members;
  final DateTime updatedAt;
  final String ownerId;

  /// Role by member id. Read it through [roleOf].
  final Map<String, String> roles;

  /// Whether anyone holding the invite link can add themselves.
  final bool linkJoinEnabled;

  /// Whether this is a guest's own copy of a demo board.
  final bool isDemoCopy;

  const Board({
    required this.id,
    required this.name,
    required this.color,
    required this.members,
    required this.updatedAt,
    required this.ownerId,
    this.roles = const {},
    this.linkJoinEnabled = false,
    this.isDemoCopy = false,
  });

  /// 'owner', 'editor', or 'viewer'. The owner always resolves to 'owner'
  /// regardless of what's in [roles]; everyone else defaults to 'editor'
  /// until explicitly demoted.
  String roleOf(String uid) {
    if (uid == ownerId) return 'owner';
    return roles[uid] ?? 'editor';
  }

  bool hasMember(String uid) => members.any((m) => m.id == uid);

  Board copyWith({
    String? id,
    String? name,
    Color? color,
    List<Member>? members,
    DateTime? updatedAt,
    String? ownerId,
    Map<String, String>? roles,
    bool? linkJoinEnabled,
    bool? isDemoCopy,
  }) => Board(
    id: id ?? this.id,
    name: name ?? this.name,
    color: color ?? this.color,
    members: members ?? this.members,
    updatedAt: updatedAt ?? this.updatedAt,
    ownerId: ownerId ?? this.ownerId,
    roles: roles ?? this.roles,
    linkJoinEnabled: linkJoinEnabled ?? this.linkJoinEnabled,
    isDemoCopy: isDemoCopy ?? this.isDemoCopy,
  );

  @override
  bool operator ==(Object other) =>
      other is Board &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      listEquals(other.members, members) &&
      other.updatedAt == updatedAt &&
      other.ownerId == ownerId &&
      mapEquals(other.roles, roles) &&
      other.linkJoinEnabled == linkJoinEnabled &&
      other.isDemoCopy == isDemoCopy;

  @override
  int get hashCode => Object.hash(
    id,
    name,
    color,
    Object.hashAll(members),
    updatedAt,
    ownerId,
    Object.hashAllUnordered([for (final e in roles.entries) Object.hash(e.key, e.value)]),
    linkJoinEnabled,
    isDemoCopy,
  );
}
