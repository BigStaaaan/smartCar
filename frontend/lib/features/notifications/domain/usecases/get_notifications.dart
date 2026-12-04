import '../entities/notification.dart';
import '../repositories/notifications_repository.dart';

class GetNotifications {
  const GetNotifications(this._repository);
  final NotificationsRepository _repository;
  Future<List<AppNotification>> call() => _repository.getNotifications();
}
