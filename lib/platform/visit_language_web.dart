import 'package:flutter/foundation.dart' show debugPrint;
import 'package:web/web.dart' as web;

import '../domain/rules/start_language.dart';

const _key = 'lang';

/// The language `?lang=` asks for, and the one it asked for earlier in this
/// visit. A valid one is kept for the rest of the visit: until the tab closes,
/// so a reload keeps it.
///
/// Like `captureInitialDeepLink`, call it before Flutter tidies the address.
({String? address, String? visit}) captureVisitLanguage() {
  String? address;
  try {
    address = Uri.base.queryParameters[_key];
  } on Object catch (e) {
    debugPrint('The address could not be read for a language: $e');
  }
  try {
    // Throws where the browser blocks storage; the app works without it.
    final visit = web.window.sessionStorage.getItem(_key);
    if (AppLanguage.fromCode(address) != null) web.window.sessionStorage.setItem(_key, address!);
    return (address: address, visit: visit);
  } on Object catch (e) {
    debugPrint('The language of this visit could not be kept: $e');
    return (address: address, visit: null);
  }
}

/// Forgets the visit's language, once someone has chosen one themselves. Also
/// takes it out of the address, or a reload would ask for it again.
void endVisitLanguage() {
  try {
    web.window.sessionStorage.removeItem(_key);
    final url = web.URL(web.window.location.href);
    if (!url.searchParams.has(_key)) return;
    url.searchParams.delete(_key);
    web.window.history.replaceState(web.window.history.state, '', url.href);
  } on Object catch (e) {
    debugPrint('The language of this visit could not be forgotten: $e');
  }
}

/// Tells the browser and screen readers what language the page is in.
void setPageLanguage(String code) => web.document.documentElement?.setAttribute('lang', code);
