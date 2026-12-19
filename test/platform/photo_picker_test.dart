import 'dart:math';
import 'dart:typed_data';

import 'package:flowboard/domain/app_message.dart';
import 'package:flowboard/domain/failures.dart';
import 'package:flowboard/platform/photo_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  /// Noise: the hardest thing there is to compress.
  Uint8List noise(int width, int height) {
    final random = Random(1);
    final image = img.Image(width: width, height: height);
    for (final pixel in image) {
      pixel.setRgb(random.nextInt(256), random.nextInt(256), random.nextInt(256));
    }
    return img.encodePng(image);
  }

  Uint8List shrink(Uint8List bytes, {int maxBytes = 180 * 1024}) =>
      shrinkPhoto(bytes, tooLarge: MessageCode.photoTooLarge, maxBytes: maxBytes, quality: 82);

  Matcher says(String message) =>
      throwsA(isA<ValidationFailure>().having((f) => f.message, 'message', contains(message)));

  test('the longest side becomes 256, whichever it is', () {
    final wide = img.decodeJpg(shrink(noise(512, 128)))!;
    expect((wide.width, wide.height), (256, 64));
    final tall = img.decodeJpg(shrink(noise(128, 512)))!;
    expect((tall.width, tall.height), (64, 256));
  });

  test('a small photo keeps its size', () {
    final small = img.decodeJpg(shrink(noise(20, 10)))!;
    expect((small.width, small.height), (20, 10));
  });

  test('quality goes down until it fits', () {
    final photo = noise(256, 256);
    final full = shrink(photo).length;
    final limit = (full * 0.7).round();
    expect(shrink(photo, maxBytes: limit).length, lessThanOrEqualTo(limit));
  });

  test('says why a file cannot be used', () {
    expect(() => shrink(Uint8List.fromList([1, 2, 3])), says('could not be read as an image'));
    expect(() => shrink(noise(256, 256), maxBytes: 100), says('That photo is too large'));
  });
}
