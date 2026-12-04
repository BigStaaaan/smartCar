import '../entities/notification.dart';

abstract interface class NotificationsRepository {
  Future<List<AppNotification>> getNotifications();
  Future<void> markRead(String id);
  Future<void> registerToken(String token, String platform);
  Future<void> unregisterToken(String token);
}
