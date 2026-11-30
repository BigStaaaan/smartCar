import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcar/features/vehicles/data/api_vehicle_repository.dart';
import 'package:smartcar/features/vehicles/domain/vehicle.dart';

void main() {
  final png = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
  final details = (
    make: 'Dacia',
    model: 'Logan',
    color: 'Grise',
    year: null as int?,
    registrationNumber: '12345 | A | 1',
    passengerCapacity: 4,
    photo: png,
    registrationPhoto: null as Uint8List?,
  );
  late List<RequestOptions> requests;
  late Dio dio;
  late ApiVehicleRepository repository;
  setUp(() {
    requests = [];
    dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final value = {
        'id': 'v1',
        'verificationStatus': 'REJECTED',
        if (options.path != '/vehicles') 'rejectionReason': 'Carte illisible',
        'make': 'Dacia',
        'model': 'Logan',
        'color': 'Grise',
        'year': null,
        'registrationNumber': '12345 | A | 1',
        'passengerCapacity': 4,
        'photo': 'iVBORw0KGgo=',
        if (options.path != '/vehicles') 'registrationPhoto': 'iVBORw0KGgo=',
      };
      handler.resolve(Response(
        requestOptions: options,
        data: options.method == 'DELETE'
            ? null
            : options.method == 'GET' && options.path == '/vehicles'
                ? [value]
                : value,
      ));
    }));
    repository = ApiVehicleRepository(dio, () async => 'test-token');
  });
  tearDown(() => dio.close(force: true));

  test('lists vehicles and reads the private document only from the detail',
      () async {
    final list = await repository.list();
    expect(list.single.details.photo, png);
    expect(list.single.details.registrationPhoto, isNull);
    final detail = await repository.getById('v1');
    expect(detail.details.registrationPhoto, png);
    expect(list.single.verificationStatus, VehicleVerificationStatus.rejected);
    expect(list.single.rejectionReason, isNull);
    expect(detail.rejectionReason, 'Carte illisible');
    expect(requests.map((r) => r.uri.path),
        ['/api/v1/vehicles', '/api/v1/vehicles/v1']);
    expect(
        requests
            .every((r) => r.headers['Authorization'] == 'Bearer test-token'),
        isTrue);
  });

  test('creates, updates with photo and removal flags, then deletes', () async {
    final VehicleInput withoutPhoto = (
      make: details.make,
      model: details.model,
      color: details.color,
      year: details.year,
      registrationNumber: details.registrationNumber,
      passengerCapacity: details.passengerCapacity,
      photo: null,
      registrationPhoto: null,
    );
    expect((await repository.save(withoutPhoto)).id, 'v1');
    await repository.save(details, id: 'v1');
    await repository.delete('v1');
    expect(requests.map((r) => r.method), ['POST', 'PATCH', 'DELETE']);
    expect(requests.first.data, containsPair('year', null));
    final form = requests[1].data as FormData;
    expect(Map.fromEntries(form.fields), containsPair('year', ''));
    expect(Map.fromEntries(form.fields),
        containsPair('removeRegistrationPhoto', 'true'));
    expect(form.files.single.key, 'photo');
    expect(form.files.single.value.contentType.toString(), 'image/png');
    expect(requests.last.path, '/vehicles/v1');
  });

  test('does not send requests without a token', () async {
    final anonymous = ApiVehicleRepository(dio, () async => null);
    await expectLater(anonymous.list(), throwsStateError);
    expect(requests, isEmpty);
  });
}
