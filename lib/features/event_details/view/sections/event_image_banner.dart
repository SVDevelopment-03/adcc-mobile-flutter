import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:adcc/core/widgets/whole_image.dart';

/// Event cover image. The box takes the image's own shape (up to [height]), so
/// a wide website banner is shown whole instead of having its sides cut off.
/// When the image is taller or wider than the allowed range, the whole image is
/// still shown, over a blurred copy of itself that fills the rest of the box.
class EventImageBanner extends StatefulWidget {
  final String? imagePath;
  final String? base64Image;
  final VoidCallback? onBackTap;

  /// Tallest the banner may get.
  final double height;

  /// Shortest the banner may get (very wide images).
  final double minHeight;

  final double borderRadius;
  final Color backIconColor;

  const EventImageBanner({
    super.key,
    this.imagePath,
    this.base64Image,
    this.onBackTap,
    this.height = 414,
    this.minHeight = 180,
    this.borderRadius = 20,
    this.backIconColor = const Color(0xFFB93A3A),
  });

  @override
  State<EventImageBanner> createState() => _EventImageBannerState();
}

class _EventImageBannerState extends State<EventImageBanner> {
  /// Most event images are 16:9: the box starts at that shape while loading,
  /// so the page doesn't jump when the image arrives.
  static const double _defaultAspectRatio = 16 / 9;

  /// Shapes of images already seen, so reopening an event doesn't jump at all.
  static final Map<String, double> _aspectCache = {};

  ImageProvider? _provider;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  /// Width / height of the loaded image; null until it has loaded.
  double? _aspectRatio;
  bool _failed = false;

  String? get _source =>
      (widget.base64Image?.trim().isNotEmpty == true
              ? widget.base64Image
              : widget.imagePath)
          ?.trim();

  @override
  void initState() {
    super.initState();
    _provider = _createProvider(_source);
    _aspectRatio = _aspectCache[_cacheKey(_source)];
  }

  /// Short key (a base64 image can be huge).
  static String _cacheKey(String? source) {
    final s = source ?? '';
    return s.length > 200 ? '${s.length}:${s.substring(s.length - 120)}' : s;
  }

  @override
  void didUpdateWidget(covariant EventImageBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldSource = (oldWidget.base64Image?.trim().isNotEmpty == true
            ? oldWidget.base64Image
            : oldWidget.imagePath)
        ?.trim();
    if (oldSource != _source) {
      _stopListening();
      _aspectRatio = _aspectCache[_cacheKey(_source)];
      _failed = false;
      _provider = _createProvider(_source);
      _listen();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listen();
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }

  ImageProvider? _createProvider(String? image) {
    return WholeImage.providerFor(image);
  }

  void _listen() {
    final provider = _provider;
    if (provider == null || _listener != null) return;
    final stream = provider.resolve(createLocalImageConfiguration(context));
    final listener = ImageStreamListener(
      (info, _) {
        final w = info.image.width.toDouble();
        final h = info.image.height.toDouble();
        if (w <= 0 || h <= 0) return;
        _aspectCache[_cacheKey(_source)] = w / h;
        if (!mounted) return;
        if (_aspectRatio != w / h) setState(() => _aspectRatio = w / h);
      },
      onError: (_, __) {
        if (mounted) setState(() => _failed = true);
      },
    );
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  void _stopListening() {
    if (_stream != null && _listener != null) {
      _stream!.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  Widget _imagePlaceholder() {
    return Container(
      color: const Color(0xFFE6E8EF),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        color: Colors.black38,
        size: 42,
      ),
    );
  }

  Widget _buildImage() {
    final provider = _provider;
    if (provider == null || _failed) return _imagePlaceholder();
    if (_aspectRatio == null) {
      return Container(color: const Color(0xFFE6E8EF));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        // Fills any space the whole image doesn't cover
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Image(image: provider, fit: BoxFit.cover),
        ),
        Image(
          image: provider,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _imagePlaceholder(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final maxHeight = widget.height;
        final minHeight = widget.minHeight.clamp(0, maxHeight).toDouble();
        final ratio = _aspectRatio ?? _defaultAspectRatio;
        final double bannerHeight = !width.isFinite
            ? maxHeight
            : (width / ratio).clamp(minHeight, maxHeight).toDouble();

        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            height: bannerHeight,
            width: double.infinity,
            child: Stack(
              children: [
                Positioned.fill(child: _buildImage()),

                /// Back Button
                Positioned(
                  left: 16,
                  top: 16,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: widget.onBackTap ?? () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: widget.backIconColor,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
