import 'package:dio/dio.dart';

import '../models/notification_model.dart';

class NotificationsRemoteDataSource {
  NotificationsRemoteDataSource(this._dio, this._getIdToken);
  final Dio _dio;
  final Future<String?> Function() _getIdToken;

  Future<Options> _auth() async {
    final token = await _getIdToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sign in to manage notifications.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Future<List<NotificationModel>> getNotifications() async {
    final response = await _dio.get<Map<String, dynamic>>('/notifications/',
        options: await _auth());
    return ((response.data?['notifications'] as List?) ?? const [])
        .map((value) =>
            NotificationModel.fromJson(Map<String, dynamic>.from(value as Map)))
        .toList();
  }

  Future<void> markRead(String id) async {
    await _dio.patch('/notifications/${Uri.encodeComponent(id)}/read',
        options: await _auth());
  }

  Future<void> registerToken(String token, String platform) async {
    await _dio.post('/notifications/device-tokens',
        data: {'token': token, 'platform': platform}, options: await _auth());
  }

  Future<void> unregisterToken(String token) async {
    await _dio.delete('/notifications/device-tokens',
        data: {'token': token}, options: await _auth());
  }
}
