import '../../domain/entities/notification.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../datasources/notifications_remote_datasource.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._dataSource);
  final NotificationsRemoteDataSource _dataSource;
  @override
  Future<List<AppNotification>> getNotifications() =>
      _dataSource.getNotifications();
  @override
  Future<void> markRead(String id) => _dataSource.markRead(id);
  @override
  Future<void> registerToken(String token, String platform) =>
      _dataSource.registerToken(token, platform);
  @override
  Future<void> unregisterToken(String token) =>
      _dataSource.unregisterToken(token);
}
