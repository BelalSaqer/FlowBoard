/// An id for an entry inside a document, such as a comment: [prefix] and the
/// time. [index] keeps entries made in the same loop apart.
String newId(String prefix, [int? index]) {
  final id = '$prefix-${DateTime.now().microsecondsSinceEpoch}';
  return index == null ? id : '$id-$index';
}
