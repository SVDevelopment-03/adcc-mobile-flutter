import 'dart:async';

import 'package:adcc/features/notifications/models/notification_item_model.dart';
import 'package:adcc/features/notifications/repositories/notifications_repository.dart';
import 'package:adcc/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationsRepository _repo = NotificationsRepository();
  late Future<List<NotificationItemModel>> _future;
  bool _busy = false;
  StreamSubscription<List<NotificationItemModel>>? _inboxSubscription;

  @override
  void initState() {
    super.initState();
    _future = _repo.fetchInbox();
    _inboxSubscription = _repo.inboxStream.listen((_) {
      if (!mounted) return;
      _reload();
    });
  }

  @override
  void dispose() {
    _inboxSubscription?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _future = _repo.fetchInbox();
    });
    await _future;
  }

  Future<void> _markAllRead() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _repo.markAllRead();
    await _reload();
    if (mounted) setState(() => _busy = false);
  }

  /// Runs a dashboard-defined action: a web link opens in the browser, an
  /// in-app path (e.g. `/events`) is pushed as a route.
  Future<void> _runAction(String action) async {
    final target = action.trim();
    final uri = Uri.tryParse(target);
    if (uri == null) return;

    if (uri.scheme == 'http' || uri.scheme == 'https') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    if (target.startsWith('/') && mounted) {
      Navigator.of(context).pushNamed(target);
    }
  }

  String _formatCreatedAt(BuildContext context, DateTime? createdAt) {
    if (createdAt == null) return '';
    final local = createdAt.toLocal();
    final time = TimeOfDay.fromDateTime(local).format(context);
    if (DateUtils.isSameDay(local, DateTime.now())) return time;
    final date = MaterialLocalizations.of(context).formatShortDate(local);
    return '$date, $time';
  }

  Future<void> _openNotification(NotificationItemModel item) async {
    if (_busy) return;
    setState(() => _busy = true);

    if (!item.isRead) {
      await _repo.markRead(item.id);
    }

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      // Size to the content (up to 85% of the screen) so a long message is
      // not cut off at the default half-height.
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final createdAtText = item.createdAt != null
            ? MaterialLocalizations.of(context)
                .formatFullDate(item.createdAt!.toLocal())
            : AppLocalizations.of(context)!.just_now;
        final actions = item.actions;

        // SafeArea keeps the text clear of the system navigation bar; the
        // scroll view handles messages taller than the sheet.
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                      if (!item.isRead)
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: AppColors.deepRed,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    createdAtText,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  if (item.imageUrl != null &&
                      item.imageUrl!.trim().isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _NotificationImage(
                      imageUrl: item.imageUrl!.trim(),
                      maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    item.body,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14,
                      height: 1.45,
                      color: Color(0xFF374151),
                    ),
                  ),
                  if (actions.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final action in actions)
                          OutlinedButton(
                            onPressed: () {
                              Navigator.of(context).pop();
                              _runAction(action['action']!);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.deepRed,
                              side: const BorderSide(color: AppColors.deepRed),
                            ),
                            child: Text(
                              action['title']!,
                              style: const TextStyle(fontFamily: 'Outfit'),
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (item.type != null &&
                      item.type!.trim().isNotEmpty &&
                      item.type!.trim().toLowerCase() != 'general') ...[
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context)!
                          .notification_type(item.type!),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );

    await _reload();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F5F0),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.notifications),
        backgroundColor: AppColors.deepRed,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _busy ? null : _markAllRead,
            child: Text(
              AppLocalizations.of(context)!.markAllRead,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Outfit',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<List<NotificationItemModel>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final list = snapshot.data ?? const [];
            if (list.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(
                      child: Text(
                          AppLocalizations.of(context)!.noNotificationsYet)),
                ],
              );
            }

            final unreadCount = list.where((item) => !item.isRead).length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFE7E5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.notifications_active_outlined,
                          color: AppColors.deepRed,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.notification_inbox,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              AppLocalizations.of(context)!
                                  .unread_notifications(unreadCount),
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...list.map((item) {
                  final createdAtText =
                      _formatCreatedAt(context, item.createdAt);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _openNotification(item),
                      borderRadius: BorderRadius.circular(18),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: item.isRead
                              ? Colors.white
                              : const Color(0xFFFFF7F7),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: item.isRead
                                ? const Color(0xFFF1F5F9)
                                : const Color(0xFFF2B8B5),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.035),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: item.isRead
                                    ? const Color(0xFFF3F4F6)
                                    : const Color(0xFFFFE7E5),
                                shape: BoxShape.circle,
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: item.imageUrl != null &&
                                        item.imageUrl!.trim().isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: item.imageUrl!,
                                        fit: BoxFit.cover,
                                        width: 44,
                                        height: 44,
                                        placeholder: (context, url) => Icon(
                                          item.isRead
                                              ? Icons.notifications_none_rounded
                                              : Icons
                                                  .notifications_active_rounded,
                                          color: AppColors.deepRed,
                                          size: 22,
                                        ),
                                        errorWidget: (context, url, error) =>
                                            Icon(
                                          item.isRead
                                              ? Icons.notifications_none_rounded
                                              : Icons
                                                  .notifications_active_rounded,
                                          color: AppColors.deepRed,
                                          size: 22,
                                        ),
                                      )
                                    : Icon(
                                        item.isRead
                                            ? Icons.notifications_none_rounded
                                            : Icons
                                                .notifications_active_rounded,
                                        color: AppColors.deepRed,
                                        size: 22,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 15,
                                            fontWeight: item.isRead
                                                ? FontWeight.w600
                                                : FontWeight.w700,
                                            color: const Color(0xFF111827),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      if (!item.isRead)
                                        Container(
                                          width: 10,
                                          height: 10,
                                          margin: const EdgeInsets.only(top: 4),
                                          decoration: const BoxDecoration(
                                            color: AppColors.deepRed,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 13,
                                      height: 1.4,
                                      color: Color(0xFF4B5563),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      // "general" is only the backend's default
                                      // category, not something to label
                                      if (item.type != null &&
                                          item.type!.trim().isNotEmpty &&
                                          item.type!.trim().toLowerCase() !=
                                              'general')
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF1F1),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            item.type!,
                                            style: const TextStyle(
                                              fontFamily: 'Outfit',
                                              fontSize: 11,
                                              color: AppColors.deepRed,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      const Spacer(),
                                      Text(
                                        createdAtText,
                                        style: const TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 11,
                                          color: Color(0xFF9CA3AF),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Notification image shown whole (never cropped): full width at its own
/// aspect ratio, capped at [maxHeight]. Tap opens a full-screen zoomable view.
class _NotificationImage extends StatelessWidget {
  const _NotificationImage({required this.imageUrl, required this.maxHeight});

  final String imageUrl;
  final double maxHeight;

  void _openFullScreen(BuildContext context) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (context, _, __) => _FullScreenImage(imageUrl: imageUrl),
        transitionsBuilder: (context, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openFullScreen(context),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F7F8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDEDF0)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Hero(
              tag: imageUrl,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                width: double.infinity,
                // contain = the whole image is visible, nothing is cut off
                fit: BoxFit.contain,
                placeholder: (context, url) => const SizedBox(
                  height: 200,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
                errorWidget: (context, url, error) => const SizedBox(
                  height: 160,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined,
                        color: Color(0xFF9CA3AF)),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.zoom_out_map_rounded,
                    size: 16, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen viewer with pinch-to-zoom; tap the close button or swipe back.
class _FullScreenImage extends StatelessWidget {
  const _FullScreenImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: Hero(
                  tag: imageUrl,
                  child: CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    errorWidget: (context, url, error) => const Icon(
                        Icons.broken_image_outlined,
                        color: Colors.white54,
                        size: 48),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
