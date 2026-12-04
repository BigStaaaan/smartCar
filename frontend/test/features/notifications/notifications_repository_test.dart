import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcar/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:smartcar/features/notifications/data/repositories/notifications_repository_impl.dart';

void main() {
  test('parses inbox, marks items read, and registers/unregisters FCM tokens',
      () async {
    final requests = <RequestOptions>[];
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final Object data = switch ((options.method, options.path)) {
        ('GET', '/notifications/') => {
            'notifications': [
              {
                'id': 'n1',
                'title': 'Ride confirmed',
                'body': 'Your trip is confirmed',
                'data': {'bookingId': 'b1'},
                'readAt': null,
                'createdAt': '2026-12-03T10:00:00.000Z',
              }
            ]
          },
        ('PATCH', '/notifications/n1/read') => {
            'id': 'n1',
            'readAt': '2026-12-03T10:01:00.000Z'
          },
        _ => {'ok': true},
      };
      handler.resolve(Response<dynamic>(
          requestOptions: options, data: data, statusCode: 200));
    }));
    final repository = NotificationsRepositoryImpl(
      NotificationsRemoteDataSource(dio, () async => 'id-token'),
    );

    final items = await repository.getNotifications();
    expect(items.single.id, 'n1');
    expect(items.single.isRead, isFalse);
    expect(items.single.data['bookingId'], 'b1');
    await repository.markRead('n1');
    await repository.registerToken('fcm-token', 'android');
    await repository.unregisterToken('fcm-token');

    expect(requests.map((request) => request.method),
        ['GET', 'PATCH', 'POST', 'DELETE']);
    expect(
        requests.every(
            (request) => request.headers['Authorization'] == 'Bearer id-token'),
        isTrue);
    expect(requests[2].data, {'token': 'fcm-token', 'platform': 'android'});
    expect(requests[3].data, {'token': 'fcm-token'});
    dio.close(force: true);
  });

  test('requires an authenticated Firebase token', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    final repository = NotificationsRepositoryImpl(
      NotificationsRemoteDataSource(dio, () async => null),
    );
    await expectLater(
        repository.getNotifications(), throwsA(isA<StateError>()));
    dio.close(force: true);
  });
}
