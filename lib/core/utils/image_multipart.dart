import 'package:dio/dio.dart';

/// Builds a [MultipartFile] for an image with an explicit image/* content type.
///
/// Dio's `MultipartFile.fromFile` defaults to `application/octet-stream`, which
/// the backend upload filter rejects ("Only image files are allowed"), so the
/// MIME type must be derived from the file extension.
Future<MultipartFile> imageMultipartFromPath(String path) {
  final fileName = path.split(RegExp(r'[\\/]')).last;
  return MultipartFile.fromFile(
    path,
    filename: fileName,
    contentType: imageMediaTypeForName(fileName),
  );
}

DioMediaType imageMediaTypeForName(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : '';
  switch (ext) {
    case 'png':
      return DioMediaType('image', 'png');
    case 'webp':
      return DioMediaType('image', 'webp');
    case 'gif':
      return DioMediaType('image', 'gif');
    case 'heic':
      return DioMediaType('image', 'heic');
    case 'heif':
      return DioMediaType('image', 'heif');
    default:
      // image_picker re-encodes to JPEG when imageQuality is set.
      return DioMediaType('image', 'jpeg');
  }
}
