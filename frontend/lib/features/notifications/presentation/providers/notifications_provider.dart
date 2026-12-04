import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/dio_client.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../data/datasources/notifications_remote_datasource.dart';
import '../../data/repositories/notifications_repository_impl.dart';
import '../../data/services/fcm_lifecycle_service.dart';
import '../../domain/entities/notification.dart';
import '../../domain/usecases/get_notifications.dart';
import '../../domain/usecases/mark_notification_read.dart';

final _lastFirebaseBearerProvider = StateProvider<String?>((ref) => null);

final notificationsRepositoryProvider =
    Provider<NotificationsRepositoryImpl>((ref) {
  return NotificationsRepositoryImpl(NotificationsRemoteDataSource(
    ref.watch(driverApiDioProvider),
    () async =>
        FirebaseAuth.instance.currentUser?.getIdToken() ??
        ref.read(_lastFirebaseBearerProvider),
  ));
});

final getNotificationsProvider = Provider(
    (ref) => GetNotifications(ref.watch(notificationsRepositoryProvider)));
final markNotificationReadProvider = Provider(
    (ref) => MarkNotificationRead(ref.watch(notificationsRepositoryProvider)));
final notificationsProvider =
    FutureProvider<List<AppNotification>>((ref) async {
  ref.watch(notificationRuntimeProvider);
  return ref.watch(getNotificationsProvider).call();
});

final notificationRuntimeProvider = Provider<NotificationRuntime>((ref) {
  final runtime = NotificationRuntime(ref);
  ref.listen(authProvider.select((state) => state.user?.id), (previous, next) {
    if (next != null) runtime.start();
    if (previous != null && next == null) unawaited(runtime.stop());
  }, fireImmediately: true);
  ref.onDispose(runtime.dispose);
  return runtime;
});

final fcmLifecycleProvider = Provider<FcmLifecycleService>((ref) {
  final service = FcmLifecycleService(
    fcm: FirebaseFcmAdapter(FirebaseMessaging.instance),
    repository: ref.watch(notificationsRepositoryProvider),
    getBearerToken: () async =>
        FirebaseAuth.instance.currentUser?.getIdToken() ??
        ref.read(_lastFirebaseBearerProvider),
    platform: kIsWeb
        ? 'web'
        : defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
  );
  ref.onDispose(service.dispose);
  return service;
});

final notificationTapProvider = StreamProvider<Map<String, dynamic>>(
  (ref) => ref.watch(fcmLifecycleProvider).openedMessages,
);

final foregroundNotificationProvider = StreamProvider<Map<String, dynamic>>(
  (ref) => ref.watch(fcmLifecycleProvider).foregroundMessages,
);

final notificationLifecycleProvider = Provider<void>((ref) {
  ref.watch(notificationRuntimeProvider);
});

class NotificationRuntime {
  NotificationRuntime(this._ref);
  final Ref _ref;
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    final bearer = await FirebaseAuth.instance.currentUser?.getIdToken();
    _ref.read(_lastFirebaseBearerProvider.notifier).state = bearer;
    await _ref.read(fcmLifecycleProvider).start();
  }

  Future<void> markRead(String id) async {
    await _ref.read(markNotificationReadProvider).call(id);
    _ref.invalidate(notificationsProvider);
  }

  Future<void> stop() async {
    await _ref.read(fcmLifecycleProvider).stop();
    _ref.read(_lastFirebaseBearerProvider.notifier).state = null;
    _started = false;
  }

  void dispose() {
    unawaited(_ref.read(fcmLifecycleProvider).dispose());
  }
}
