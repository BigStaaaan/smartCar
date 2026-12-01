import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/presentation/providers/auth_provider.dart';

final driverApiDioProvider = Provider<Dio>((ref) {
  ref.watch(authProvider.select((state) => state.user?.id));
  final dio = Dio(BaseOptions(
    baseUrl: const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: kIsWeb
          ? 'http://127.0.0.1:3000/api/v1'
          : 'http://10.0.2.2:3000/api/v1',
    ),
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
  ));
  ref.onDispose(() => dio.close(force: true));
  return dio;
});
