import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../domain/app_message.dart';
import '../domain/failures.dart';

const _longestSide = 256;
const _lowestQuality = 25;

/// Lets the person choose a photo and returns it as a small base64 JPEG, or
/// null if they chose nothing. [tooLarge] is the message for one that will not
/// fit [maxBytes].
///
/// Call it directly from a tap. Browsers only open the file dialog for a real
/// gesture, and an `await` on the way here (a confirmation dialog, say) breaks
/// that link: nothing would open, without an error.
Future<String?> pickPhoto({required MessageCode tooLarge, required int maxBytes, required int quality}) async {
  final XFile? file;
  try {
    file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
  } on Exception catch (e) {
    debugPrint('Photo picker: $e');
    throw const ValidationFailure(AppMessage(MessageCode.pickerFailed));
  }
  if (file == null) return null;
  return base64Encode(shrinkPhoto(await file.readAsBytes(), tooLarge: tooLarge, maxBytes: maxBytes, quality: quality));
}

/// Scales [bytes] down and lowers the JPEG [quality] until it fits [maxBytes].
///
/// Photos are stored inside Firestore documents, which are limited to 1 MiB:
/// Firebase Storage needs a paid plan. Throws a [ValidationFailure] when this
/// is not an image or will not fit.
Uint8List shrinkPhoto(Uint8List bytes, {required MessageCode tooLarge, required int maxBytes, required int quality}) {
  final decoded = _decode(bytes);
  if (decoded == null) throw const ValidationFailure(AppMessage(MessageCode.notAnImage));

  final landscape = decoded.width >= decoded.height;
  final small = (landscape ? decoded.width : decoded.height) > _longestSide
      ? img.copyResize(decoded, width: landscape ? _longestSide : null, height: landscape ? null : _longestSide)
      : decoded;

  var jpg = img.encodeJpg(small, quality: quality);
  while (jpg.length > maxBytes && quality > _lowestQuality) {
    quality -= 15;
    jpg = img.encodeJpg(small, quality: quality);
  }
  if (jpg.length > maxBytes) {
    throw ValidationFailure(AppMessage(tooLarge));
  }
  return jpg;
}

img.Image? _decode(Uint8List bytes) {
  try {
    return img.decodeImage(bytes);
  } on Object catch (e) {
    // The decoders don't always return null for a broken file. Some read past
    // its end and throw a RangeError.
    debugPrint('Image decoder: $e');
    return null;
  }
}
