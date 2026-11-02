import 'package:flutter/material.dart';
import '../data/notification_feed.dart';
import '../models/app_notification.dart';
import '../services/notification_prefs.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_card.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static const _orange = Color(0xFFF2A33A);

  static (IconData, Color) _look(String type) {
    switch (type) {
      case 'expense':
        return (Icons.north_east_rounded, AppColors.error);
      case 'income':
        return (Icons.south_west_rounded, AppColors.primary);
      case 'budget_warning':
        return (Icons.warning_amber_rounded, _orange);
      case 'budget_over':
        return (Icons.error_outline_rounded, AppColors.error);
      case 'currency':
        return (Icons.currency_exchange_rounded, AppColors.primary);
      default:
        return (Icons.account_balance_wallet_outlined, AppColors.primary);
    }
  }

  static String _ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24 && Fmt.sameDay(d, DateTime.now())) {
      return '${diff.inHours} h ago';
    }
    return Fmt.dayLabel(d);
  }

  @override
  Widget build(BuildContext context) {
    final feed = NotificationFeed.instance;
    final prefs = NotificationPrefs.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications',
            style: TextStyle(fontWeight: FontWeight.w800)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'read') feed.markAllRead();
              if (v == 'clear') feed.clearAll();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'read', child: Text('Mark all as read')),
              PopupMenuItem(value: 'clear', child: Text('Clear all')),
            ],
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([feed, prefs]),
        builder: (context, _) {
          if (!prefs.enabled) {
            return _Message(
              icon: Icons.notifications_off_outlined,
              title: 'Notifications are off',
              text: 'Turn them on to see what happens in your account here.',
              action: FilledButton(
                onPressed: () => prefs.setEnabled(true),
                child: const Text('Turn on'),
              ),
            );
          }
          if (feed.loading && feed.items.isEmpty) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (feed.error != null && feed.items.isEmpty) {
            return _Message(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load',
              text: feed.error!,
              action: FilledButton(
                onPressed: feed.load,
                child: const Text('Try again'),
              ),
            );
          }
          if (feed.items.isEmpty) {
            return const _Message(
              icon: Icons.notifications_none_rounded,
              title: 'No notifications yet',
              text:
              'They appear here when you add, edit or delete a transaction, and when your budget runs low.',
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: feed.load,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: feed.items.length,
              itemBuilder: (context, i) {
                final n = feed.items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Dismissible(
                    key: ValueKey(n.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.error),
                    ),
                    onDismissed: (_) => feed.remove(n.id),
                    child: _Tile(n: n, onTap: () => feed.markRead(n.id)),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final AppNotification n;
  final VoidCallback onTap;
  const _Tile({required this.n, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = NotificationsPage._look(n.type);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(n.title,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight:
                                n.isRead ? FontWeight.w600 : FontWeight.w800,
                                color: AppColors.textPrimary)),
                      ),
                      if (!n.isRead)
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                              color: Color(0xFFFFB84D),
                              shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(n.message,
                      style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Text(NotificationsPage._ago(n.createdAt),
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Widget? action;
  const _Message(
      {required this.icon,
        required this.title,
        required this.text,
        this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.12),
              ),
              child: Icon(icon, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text(title,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AppColors.textSecondary)),
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}
