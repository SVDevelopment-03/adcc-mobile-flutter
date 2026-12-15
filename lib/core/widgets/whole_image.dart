import 'dart:convert';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Shows the whole image (never cropped) inside a box of any shape: the image
/// is fitted with [BoxFit.contain] and a blurred copy of it fills the rest of
/// the box, so there are no empty bars.
///
/// [imagePadding] keeps the sharp image out of part of the box (for example
/// above an overlay at the bottom) while the blur still fills all of it.
class WholeImage extends StatelessWidget {
  final ImageProvider image;
  final EdgeInsetsGeometry imagePadding;
  final Alignment alignment;
  final ImageErrorWidgetBuilder? errorBuilder;

  const WholeImage({
    super.key,
    required this.image,
    this.imagePadding = EdgeInsets.zero,
    this.alignment = Alignment.center,
    this.errorBuilder,
  });

  /// Width images are decoded at. Event banners are uploaded at ~4000 px
  /// (~36 MB decoded each), which overflowed the in-memory image cache so
  /// every image re-downloaded and re-decoded when scrolled back into view.
  /// 1080 px is full-width sharp on phones and ~4 MB decoded.
  static const int decodeWidth = 1080;

  /// Disk-cached network image, decoded at [decodeWidth]. The same URL
  /// always gives an equal provider, so the decoded image is shared between
  /// screens and survives scrolling.
  static ImageProvider network(String url) => ResizeImage(
        CachedNetworkImageProvider(url),
        width: decodeWidth,
        policy: ResizeImagePolicy.fit,
      );

  // MemoryImage compares by the byte list's identity, so decoding the same
  // base64 string again would miss the cache: keep one provider per string.
  static final Map<String, ImageProvider> _memoryProviders = {};

  /// Image provider for a web URL, a data URI / bare base64 string, or an
  /// app asset path. Null when [source] is empty or can't be decoded.
  static ImageProvider? providerFor(String? source) {
    final s = source?.trim() ?? '';
    if (s.isEmpty) return null;
    if (s.startsWith('http://') || s.startsWith('https://')) {
      return network(s);
    }
    if (s.startsWith('assets/')) return AssetImage(s);
    final cached = _memoryProviders[s];
    if (cached != null) return cached;
    try {
      final provider = ResizeImage(
        MemoryImage(base64Decode(s.contains(',') ? s.split(',').last : s)),
        width: decodeWidth,
        policy: ResizeImagePolicy.fit,
      );
      if (_memoryProviders.length > 50) _memoryProviders.clear();
      return _memoryProviders[s] = provider;
    } catch (_) {
      return null;
    }
  }

  /// [WholeImage] for any image source string; [fallback] when there is no
  /// image or it fails to load.
  static Widget fromSource(
    String? source, {
    Widget? fallback,
    EdgeInsetsGeometry imagePadding = EdgeInsets.zero,
    Alignment alignment = Alignment.center,
  }) {
    final fb = fallback ?? Container(color: const Color(0xFFE6E8EF));
    final provider = providerFor(source);
    if (provider == null) return fb;
    return WholeImage(
      image: provider,
      imagePadding: imagePadding,
      alignment: alignment,
      errorBuilder: (_, __, ___) => fb,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Image(
              image: image,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        Padding(
          padding: imagePadding,
          child: Image(
            image: image,
            fit: BoxFit.contain,
            alignment: alignment,
            gaplessPlayback: true,
            errorBuilder: errorBuilder,
          ),
        ),
      ],
    );
  }
}
