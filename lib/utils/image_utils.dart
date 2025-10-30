import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Future<Uint8List> compressAndResizeImage(Uint8List originalBytes,
    {int targetWidth = 1200, int targetHeight = 675, int quality = 80}) async {
  return compute(_compressImageInIsolate, {
    'bytes': originalBytes,
    'width': targetWidth,
    'height': targetHeight,
    'quality': quality,
  });
}

Future<Uint8List> _compressImageInIsolate(Map<String, dynamic> params) async {
  final bytes = params['bytes'] as Uint8List;
  final width = params['width'] as int;
  final height = params['height'] as int;
  final quality = params['quality'] as int;

  final original = img.decodeImage(bytes);
  if (original == null) {
    throw Exception("Could not decode image");
  }

  final resized = img.copyResize(original, width: width, height: height);
  return Uint8List.fromList(img.encodeJpg(resized, quality: quality));
}
