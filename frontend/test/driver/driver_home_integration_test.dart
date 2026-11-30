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
import 'package:smartcar/features/trips/presentation/pages/active_trip_page.dart';
import 'package:smartcar/features/trips/presentation/pages/my_trips_page.dart';
import 'package:smartcar/features/trips/presentation/pages/publish_trip_page.dart';
import 'package:smartcar/features/vehicles/data/api_vehicle_repository.dart';
import 'package:smartcar/features/vehicles/presentation/vehicle_provider.dart';
import 'package:smartcar/features/vehicles/presentation/vehicles_page.dart';

class TestAuthNotifier extends AuthNotifier {
  TestAuthNotifier() {
    switchMode('PASSENGER');
  }

  Map<String, dynamic>? activation;
  void requireActivation() {
    state = const AuthState(
      user: AuthUser(
        id: 'driver-one',
        email: 'driver@example.com',
        displayName: 'Salma Test',
        isUniversityVerified: true,
      ),
    );
  }

  @override
  Future<bool> activateDriver(Map<String, dynamic> driverProfile) async {
    activation = driverProfile;
    return switchMode('DRIVER');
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
    final auth = TestAuthNotifier();
    final dio = Dio();
    addTearDown(() => dio.close(force: true));
    final activeTrip = <String, dynamic>{
      'id': 'active-trip',
      'status': 'in_progress',
      'details': {
        'origin': 'Gare de test',
        'destination': 'Campus de test',
        'departureAt': DateTime.now()
            .subtract(const Duration(hours: 1))
            .toUtc()
            .toIso8601String(),
        'vehicleId': 'vehicle',
        'seats': 2,
      },
    };
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      final data = switch (options.path) {
        '/vehicles' => <dynamic>[],
        '/trips' => [activeTrip],
        '/trips/active-trip' => activeTrip,
        '/trips/active-trip/complete' => activeTrip..['status'] = 'completed',
        _ => throw StateError('Unexpected endpoint: ${options.path}'),
      };
      handler.resolve(Response(requestOptions: options, data: data));
    }));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => auth),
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

    final vehicleCount = find.text('0 véhicules');
    await tester.ensureVisible(vehicleCount);
    await tester.tap(vehicleCount);
    await tester.pumpAndSettle();
    expect(find.byType(VehiclesPage), findsOneWidget);
    expect(find.text('Dacia Logan'), findsNothing);
    expect(find.text('Aucun véhicule'), findsOneWidget);
    expect(find.text('Démonstration · données temporaires'), findsNothing);
    Navigator.of(tester.element(find.byType(VehiclesPage))).pop();
    await tester.pumpAndSettle();

    final activeMetric = find.text('En cours').last;
    await tester.ensureVisible(activeMetric);
    await tester.tap(activeMetric);
    await tester.pumpAndSettle();
    expect(find.byType(ActiveTripPage), findsOneWidget);
    await tester.tap(find.byTooltip('Retour au Dashboard'));
    await tester.pumpAndSettle();

    final openTrip = find.text('Voir le trajet');
    await tester.ensureVisible(openTrip);
    await tester.tap(openTrip);
    await tester.pumpAndSettle();
    final completeTrip = find.text('Terminer le trajet');
    await tester.ensureVisible(completeTrip);
    await tester.tap(completeTrip);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer la fin du trajet'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveTripPage), findsNothing);
    await tester.tap(find.byTooltip('Retour au Dashboard'));
    await tester.pumpAndSettle();

    final historyMetric = find.text('Terminés');
    await tester.ensureVisible(historyMetric);
    await tester.tap(historyMetric);
    await tester.pumpAndSettle();
    expect(tester.widget<MyTripsPage>(find.byType(MyTripsPage)).showHistory,
        isTrue);
    expect(find.text('Gare de test'), findsOneWidget);
    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();
    final dashboardScroll = tester.widget<SingleChildScrollView>(
      find
          .descendant(
            of: find.byType(DriverHomePage),
            matching: find.byType(SingleChildScrollView),
          )
          .first,
    );
    expect(dashboardScroll.controller!.offset, 0);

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
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await switchMode('Switch to Passenger Mode');
    expect(find.text('Find a campus ride'), findsOneWidget);
    expect(find.byType(DriverHomePage), findsNothing);
    auth.requireActivation();
    await tester.pumpAndSettle();
    await switchMode('Switch to Driver Mode');
    expect(find.text('Activate Driver Mode'), findsOneWidget);
    final fields = find.byType(TextFormField);
    for (final (index, value)
        in ['PERMIS-TEST', 'Dacia', 'Logan', '12345 A 1', '4'].indexed) {
      final field = fields.at(index);
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }
    await tester.tap(find.text('Activate'));
    await tester.pumpAndSettle();
    expect(auth.activation?['availableSeats'], 4);
    expect(find.byType(DriverHomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
