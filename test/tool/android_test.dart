import 'dart:convert';
import 'dart:io';

import 'package:flowboard/domain/rules/invite_link.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the Android build promises, and what it and the site must agree on:
/// Android opens invite links in the app only if the two name each other.
void main() {
  test('no signing password is in the build file', () {
    final build = File('android/app/build.gradle.kts').readAsStringSync();
    expect(build, contains('.flowboard/signing.properties'));
    final passwords = RegExp(r'[pP]assword = (.*)').allMatches(build).map((m) => m[1]);
    expect(passwords, everyElement('value("password")'));
    expect(passwords, hasLength(2));
  });

  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('a release build keeps what Google sign-in looks up by name', () {
    expect(
      File('android/app/src/main/res/raw/keep.xml').readAsStringSync(),
      contains('tools:keep="@string/default_web_client_id"'),
    );
    // Where it comes from: the web client, type 3.
    expect(File('android/app/google-services.json').readAsStringSync(), contains('"client_type": 3'));
  });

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
