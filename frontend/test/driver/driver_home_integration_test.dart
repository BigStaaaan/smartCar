import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartcar/features/authentication/domain/entities/auth_user.dart';
import 'package:smartcar/features/authentication/presentation/providers/auth_provider.dart';
import 'package:smartcar/core/network/dio_client.dart';
import 'package:smartcar/features/trips/data/repositories/trip_repository_impl.dart';
import 'package:smartcar/features/trips/presentation/providers/trip_provider.dart';
import 'package:smartcar/features/driver/presentation/pages/driver_home_page.dart';
import 'package:smartcar/features/driver/presentation/pages/driver_reservation_requests_page.dart';
import 'package:smartcar/features/home/presentation/pages/home_page.dart';
import 'package:smartcar/features/trips/presentation/pages/my_trips_page.dart';
import 'package:smartcar/features/trips/presentation/pages/publish_trip_page.dart';
import 'package:smartcar/features/vehicles/data/api_vehicle_repository.dart';
import 'package:smartcar/features/vehicles/presentation/vehicle_provider.dart';
import 'package:smartcar/features/vehicles/presentation/vehicles_page.dart';

class TestAuthNotifier extends AuthNotifier {
  TestAuthNotifier() {
    switchMode('PASSENGER');
  }

  @override
  Future<bool> refreshProfile() async => true;

  @override
  Future<bool> switchMode(String activeMode) async {
    state = AuthState(
      user: AuthUser(
        id: 'driver-one',
        email: 'driver@example.com',
        displayName: 'Salma Test',
        role: 'DRIVER',
        driverProfile: const {},
        isUniversityVerified: true,
        activeMode: activeMode,
      ),
    );
    return true;
  }
}

void main() {
  testWidgets(
      'opens Driver routes from the signed-in home and returns to Passenger',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      expect(options.path, anyOf('/vehicles', '/trips'));
      handler.resolve(Response(requestOptions: options, data: <dynamic>[]));
    }));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => TestAuthNotifier()),
        driverApiDioProvider.overrideWithValue(dio),
        tripRepositoryProvider.overrideWithValue(
          ApiTripRepository(dio, () async => 'test-token'),
        ),
        vehicleRepositoryProvider.overrideWithValue(
          ApiVehicleRepository(dio, () async => 'test-token'),
        ),
      ],
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: const HomePage(),
      ),
    ));
    await tester.pumpAndSettle();

    Future<void> switchMode(String label) async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    expect(find.text('Find a campus ride'), findsOneWidget);
    await switchMode('Switch to Driver Mode');
    expect(find.byType(DriverHomePage), findsOneWidget);
    expect(find.text('Salam, Salma Test'), findsOneWidget);
    expect(find.text('Gare Marrakech'), findsNothing);

    await tester.tap(find.text('Véhicules'));
    await tester.pumpAndSettle();
    expect(find.byType(VehiclesPage), findsOneWidget);
    expect(find.text('Dacia Logan'), findsNothing);
    expect(find.text('Aucun véhicule'), findsOneWidget);
    expect(find.text('Démonstration · données temporaires'), findsNothing);
    Navigator.of(tester.element(find.byType(VehiclesPage))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Publier un trajet'));
    await tester.pumpAndSettle();
    expect(find.byType(PublishTripPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(PublishTripPage))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Trajets'));
    await tester.pumpAndSettle();
    expect(find.byType(MyTripsPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(MyTripsPage))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(tester.widget<MyTripsPage>(find.byType(MyTripsPage)).showHistory,
        isTrue);
    await tester.tap(find.text('Publier un trajet'));
    await tester.pumpAndSettle();
    expect(find.byType(PublishTripPage), findsOneWidget);
    Navigator.of(tester.element(find.byType(PublishTripPage))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(MyTripsPage))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Demandes'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverReservationRequestsPage), findsOneWidget);
    expect(
        find.text(
            'Les demandes seront disponibles après le raccordement des réservations.'),
        findsOneWidget);
    expect(find.text('Tout est traité'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await switchMode('Switch to Passenger Mode');
    expect(find.text('Find a campus ride'), findsOneWidget);
    expect(find.byType(DriverHomePage), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
