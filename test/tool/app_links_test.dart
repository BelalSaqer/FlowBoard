import 'dart:convert';
import 'dart:io';

import 'package:flowboard/domain/rules/invite_link.dart';
import 'package:flutter_test/flutter_test.dart';

/// Android opens invite links in the app only if the app and the site name each
/// other: the filter in the manifest, and /.well-known/assetlinks.json.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the app asks for invite links', () {
    expect(manifest, contains('android:autoVerify="true"'));
    expect(manifest, contains('android:host="$inviteHost" android:pathPrefix="/join/"'));
    expect(inviteLink('x'), '$inviteHost/join/x');
  });

  test('the site names the app and the keys it is signed with', () {
    final links = jsonDecode(File('web/.well-known/assetlinks.json').readAsStringSync()) as List<Object?>;
    final {'relation': relation, 'target': target as Map<String, Object?>} = links.single! as Map<String, Object?>;
    expect(relation, ['delegate_permission/common.handle_all_urls']);
    expect(gradle, contains('applicationId = "${target['package_name']}"'));
    expect(target['sha256_cert_fingerprints'], [
      for (var i = 0; i < 2; i++) matches(RegExp(r'^([0-9A-F]{2}:){31}[0-9A-F]{2}$')),
    ]);
  });
}
