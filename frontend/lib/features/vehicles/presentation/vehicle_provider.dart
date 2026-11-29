import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/presentation/providers/auth_provider.dart';
import '../../../core/services/firebase_auth_service.dart';
import '../data/api_vehicle_repository.dart';
import '../domain/vehicle.dart';

final vehicleRepositoryProvider = Provider<VehicleRepository>((ref) {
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
  return ApiVehicleRepository(dio, FirebaseAuthService().getIdToken);
});

final vehiclesProvider = AsyncNotifierProvider<VehiclesNotifier, List<Vehicle>>(
    VehiclesNotifier.new);

class VehiclesNotifier extends AsyncNotifier<List<Vehicle>> {
  @override
  Future<List<Vehicle>> build() => ref.watch(vehicleRepositoryProvider).list();

  Future<Vehicle> save(VehicleInput input, {String? id}) async {
    final saved = await ref.read(vehicleRepositoryProvider).save(input, id: id);
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData([
        for (final vehicle in current)
          if (vehicle.id == saved.id) saved else vehicle,
        if (!current.any((vehicle) => vehicle.id == saved.id)) saved,
      ]);
    }
    return saved;
  }

  Future<void> delete(String id) async {
    await ref.read(vehicleRepositoryProvider).delete(id);
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.where((vehicle) => vehicle.id != id).toList());
    }
  }
}
