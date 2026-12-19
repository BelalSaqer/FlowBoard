import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const en = AppLanguage.english;
  const ar = AppLanguage.arabic;

  test('the address comes first, then this visit, then the saved choice, then the device', () {
    expect(startLanguage(address: 'ar', visit: 'en', saved: 'en', device: 'en'), ar);
    expect(startLanguage(address: 'en', visit: 'ar', saved: 'ar', device: 'ar'), en);
    expect(startLanguage(visit: 'ar', saved: 'en', device: 'en'), ar);
    expect(startLanguage(saved: 'en', device: 'ar'), en);
    expect(startLanguage(saved: 'ar', device: 'en'), ar);
  });

  test('on the device, anything but Arabic means English', () {
    for (final tag in ['ar', 'ar-SA', 'AR_EG']) {
      expect(startLanguage(device: tag), ar, reason: tag);
    }
    for (final tag in ['en-US', 'fr', 'arn', 'und', '']) {
      expect(startLanguage(device: tag), en, reason: tag);
    }
  });

  test('a language the app does not have counts as nothing', () {
    expect(startLanguage(address: 'fr', visit: 'AR', saved: 'ar', device: 'en'), ar);
    expect(startLanguage(address: '', saved: 'system', device: 'ar'), ar);
  });
}
