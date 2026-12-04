import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/notifications_provider.dart';
import 'notification_tile.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    ref.listen(notificationTapProvider, (_, next) {
      if (next.hasValue) ref.invalidate(notificationsProvider);
    });
    ref.listen(foregroundNotificationProvider, (_, next) {
      final payload = next.valueOrNull;
      if (payload == null) return;
      ref.invalidate(notificationsProvider);
      final title = payload['title']?.toString();
      final body = payload['body']?.toString();
      if (title != null || body != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text([title, body].whereType<String>().join('\n'))),
        );
      }
    });
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(notificationsProvider),
            child: const Text('Could not load notifications. Tap to retry.'),
          ),
        ),
        data: (items) => items.isEmpty
            ? const Center(child: Text('No notifications yet.'))
            : RefreshIndicator(
                onRefresh: () => ref.refresh(notificationsProvider.future),
                child: ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) => NotificationTile(
                    notification: items[index],
                    onTap: () async {
                      if (!items[index].isRead) {
                        await ref
                            .read(notificationRuntimeProvider)
                            .markRead(items[index].id);
                      }
                    },
                  ),
                ),
              ),
      ),
    );
  }
}
