import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../vehicles/domain/vehicle.dart';
import '../../../vehicles/presentation/vehicle_provider.dart';
import '../../../vehicles/presentation/vehicle_theme.dart';
import '../../domain/entities/trip.dart';
import '../providers/trip_provider.dart';
import '../trip_api_error.dart';
import '../widgets/trip_publish_controls.dart';
import 'active_trip_page.dart';
import 'publish_trip_page.dart';

String tripDateLabel(DateTime departure) {
  const days = ['Lun.', 'Mar.', 'Mer.', 'Jeu.', 'Ven.', 'Sam.', 'Dim.'];
  const months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  final local = departure.toLocal();
  final hours = local.hour.toString().padLeft(2, '0');
  final minutes = local.minute.toString().padLeft(2, '0');
  return '${days[local.weekday - 1]} ${local.day} ${months[local.month - 1]} ${local.year} · $hours:$minutes';
}

String tripStatusLabel(Trip trip, DateTime now) {
  return switch (trip.status) {
    TripStatus.published => trip.isUpcoming(now) ? 'Publié' : 'Prêt au départ',
    TripStatus.cancelled => 'Annulé',
    TripStatus.inProgress => 'En cours',
    TripStatus.completed => 'Terminé',
  };
}

String tripContributionLabel(Trip trip) {
  final amount = trip.details.contributionDh;
  return amount == null || amount == 0 ? 'Gratuit' : '$amount DH';
}

enum TripDetailsAction { edit, cancel }

class TripDetailsPage extends ConsumerStatefulWidget {
  const TripDetailsPage({
    super.key,
    required this.trip,
    this.isPreview = false,
    this.backTooltip = 'Retour aux trajets',
    this.originCoordinates,
    this.destinationCoordinates,
    this.initialAction,
  });

  final Trip trip;
  final bool isPreview;
  final String backTooltip;
  final String? originCoordinates;
  final String? destinationCoordinates;
  final TripDetailsAction? initialAction;

  @override
  ConsumerState<TripDetailsPage> createState() => _TripDetailsPageState();
}

class _TripDetailsPageState extends ConsumerState<TripDetailsPage> {
  late Trip trip = widget.trip;
  bool _changingStatus = false;
  bool _loading = false;
  String? _loadError;
  Timer? _departureTimer;
  bool _initialActionHandled = false;

  @override
  void initState() {
    super.initState();
    if (widget.isPreview) {
      _watchDeparture();
      _scheduleInitialAction();
    } else {
      _loadTrip();
    }
  }

  Future<void> _loadTrip() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final latest = await ref.read(tripRepositoryProvider).getById(trip.id);
      if (!mounted) return;
      setState(() => trip = latest);
      _watchDeparture();
      _scheduleInitialAction();
    } catch (error) {
      if (mounted) {
        setState(() => _loadError =
            tripApiErrorMessage(error, 'Impossible de charger ce trajet.'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _departureTimer?.cancel();
    super.dispose();
  }

  void _scheduleInitialAction() {
    final action = widget.initialAction;
    if (action == null || _initialActionHandled) return;
    _initialActionHandled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !trip.isUpcoming(DateTime.now())) return;
      switch (action) {
        case TripDetailsAction.edit:
          unawaited(_editTrip());
        case TripDetailsAction.cancel:
          unawaited(_cancelTrip(context));
      }
    });
  }

  Future<void> _cancelTrip(BuildContext context) {
    if (!trip.isUpcoming(DateTime.now())) return Future.value();
    return _confirmStatusChange(
      context,
      action: 'Annuler le trajet',
      confirmation: 'Confirmer l’annulation',
      dismissLabel: 'Conserver le trajet',
      description: 'Le trajet restera visible dans les trajets annulés.',
      changeStatus: ref.read(tripRepositoryProvider).cancel,
    );
  }

  void _watchDeparture() {
    _departureTimer?.cancel();
    final now = DateTime.now();
    if (trip.isUpcoming(now)) {
      _departureTimer = Timer(trip.details.departureAt.difference(now), () {
        setState(() {});
      });
    }
  }

  void _refreshTrip(Trip updatedTrip) {
    setState(() => trip = updatedTrip);
    _watchDeparture();
    ref.invalidate(myTripsProvider);
  }

  Future<void> _editTrip() async {
    if (!trip.isUpcoming(DateTime.now())) return;
    final updatedTrip = await Navigator.of(context).push<Trip>(
      MaterialPageRoute(
        builder: (_) =>
            PublishTripPage(isPreview: widget.isPreview, tripToEdit: trip),
      ),
    );
    if (mounted && updatedTrip != null) _refreshTrip(updatedTrip);
  }

  Future<void> _confirmStatusChange(
    BuildContext themedContext, {
    required String action,
    required String confirmation,
    required Future<Trip> Function(String id) changeStatus,
    String dismissLabel = 'Retour',
    String? description,
  }) async {
    if (_changingStatus) return;
    setState(() => _changingStatus = true);
    try {
      final confirmed = await showDialog<bool>(
        context: themedContext,
        builder: (context) => AlertDialog(
          title: Text('$action ?'),
          content: description == null ? null : Text(description),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(dismissLabel)),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmation)),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final updatedTrip = await changeStatus(trip.id);
      if (mounted) _refreshTrip(updatedTrip);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(tripApiErrorMessage(
            error,
            'Changement de statut impossible. Réessayez.',
          ))),
        );
      }
    } finally {
      if (mounted) setState(() => _changingStatus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _loadError != null) {
      return Theme(
        data: driverTheme(),
        child: Scaffold(
          appBar: AppBar(
              leading: BackButton(
            onPressed: () => Navigator.of(context).maybePop(),
          )),
          body: Center(
            child: _loading
                ? const CircularProgressIndicator(
                    semanticsLabel: 'Chargement du trajet')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_loadError!, textAlign: TextAlign.center),
                      TextButton(
                          onPressed: _loadTrip, child: const Text('Réessayer')),
                    ],
                  ),
          ),
        ),
      );
    }
    final vehicles =
        ref.watch(vehiclesProvider).valueOrNull ?? const <Vehicle>[];
    final details = trip.details;
    final originCoordinates = details.origin == widget.trip.details.origin
        ? widget.originCoordinates
        : null;
    final destinationCoordinates =
        details.destination == widget.trip.details.destination
            ? widget.destinationCoordinates
            : null;
    final vehicle = vehicles
        .where((vehicle) => vehicle.id == details.vehicleId)
        .firstOrNull;
    final now = DateTime.now();
    final vehicleApproved =
        vehicle?.verificationStatus == VehicleVerificationStatus.approved ||
            (widget.isPreview && vehicle?.verificationStatus == null);
    if (trip.status == TripStatus.inProgress) {
      return ActiveTripPage(
        trip: trip,
        departureLabel: tripDateLabel(details.departureAt),
        vehicleLabel: vehicle?.name ?? 'Véhicule indisponible',
        backTooltip: widget.backTooltip,
        onComplete: _changingStatus
            ? null
            : (context) => _confirmStatusChange(
                  context,
                  action: 'Terminer le trajet',
                  confirmation: 'Confirmer la fin du trajet',
                  changeStatus: ref.read(tripRepositoryProvider).complete,
                ),
      );
    }
    return Theme(
      data: driverTheme(),
      child: Builder(
          builder: (context) => Scaffold(
                backgroundColor: driverSurface,
                body: SafeArea(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                            driverPageMargin, 24, driverPageMargin, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              TripCircleButton(
                                tooltip: widget.backTooltip,
                                onPressed: () => Navigator.maybePop(context),
                                child: const Icon(Icons.chevron_left),
                              ),
                              const Expanded(
                                  child: Center(
                                      child: DriverSectionHeader(
                                          'Détail du trajet'))),
                              const SizedBox(width: 44),
                            ]),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TripPill(tripStatusLabel(trip, now)),
                            ),
                            const SizedBox(height: driverSectionGap),
                            Text.rich(
                              TextSpan(children: [
                                TextSpan(text: details.origin),
                                TextSpan(
                                    text: ' → ',
                                    style: Theme.of(context)
                                        .textTheme
                                        .displaySmall
                                        ?.copyWith(fontSize: 26)),
                                TextSpan(text: details.destination),
                              ]),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                      fontSize: 26,
                                      height: 1.08,
                                      letterSpacing: -.8),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const DriverIconTile(Icons.schedule_outlined,
                                    size: 36),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: TripNote(
                                        tripDateLabel(details.departureAt))),
                              ],
                            ),
                            const SizedBox(height: driverSectionGap),
                            DriverCard(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    const TripNote('Itinéraire'),
                                    const SizedBox(height: 8),
                                    Row(children: [
                                      const DriverIconTile(
                                          Icons.radio_button_checked,
                                          size: 34),
                                      const SizedBox(width: 10),
                                      Expanded(child: Text(details.origin)),
                                    ]),
                                    const SizedBox(height: 8),
                                    Row(children: [
                                      const DriverIconTile(
                                          Icons.location_on_outlined,
                                          size: 34),
                                      const SizedBox(width: 10),
                                      Expanded(
                                          child: Text(details.destination)),
                                    ]),
                                    if (originCoordinates
                                        case final coordinates?)
                                      TripNote('Départ · $coordinates'),
                                    if (destinationCoordinates
                                        case final coordinates?)
                                      TripNote('Destination · $coordinates'),
                                  ]),
                            ),
                            const SizedBox(height: driverSectionGap),
                            Align(
                                alignment: Alignment.centerLeft,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                      color: driverAccent,
                                      borderRadius: BorderRadius.circular(20)),
                                  child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      child: Text(tripContributionLabel(trip),
                                          style: const TextStyle(
                                              color: driverOnAccent))),
                                )),
                            const SizedBox(height: driverSectionGap),
                            DriverCard(
                              padding: 12,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(children: [
                                    const SizedBox(
                                        width: 64,
                                        height: 36,
                                        child: TripVehicleDrawing()),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const TripNote('Véhicule utilisé'),
                                            Text(
                                                vehicle?.name ??
                                                    'Véhicule indisponible',
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w800)),
                                            if (vehicle != null)
                                              TripNote(vehicle
                                                  .details.registrationNumber),
                                          ]),
                                    ),
                                  ]),
                                  const Divider(height: 16),
                                  Row(children: [
                                    const Icon(Icons.event_seat_outlined,
                                        color: driverAccent, size: 18),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                        child: Text('Places proposées',
                                            style: TextStyle(
                                                fontWeight: FontWeight.w800))),
                                    Text('${details.seats}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                  ]),
                                ],
                              ),
                            ),
                            if (trip.isUpcoming(now)) ...[
                              const SizedBox(height: driverSectionGap),
                              Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    OutlinedButton.icon(
                                        onPressed:
                                            _changingStatus ? null : _editTrip,
                                        icon: const Icon(Icons.edit_outlined),
                                        label: const Text('Modifier')),
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                            foregroundColor: driverError,
                                            side: const BorderSide(
                                                color: driverError)),
                                        onPressed: _changingStatus
                                            ? null
                                            : () => _cancelTrip(context),
                                        icon: const Icon(Icons.cancel_outlined),
                                        label: const Text('Annuler le trajet')),
                                  ]),
                            ],
                            if (trip.canStart(now)) ...[
                              const SizedBox(height: driverSectionGap),
                              if (!vehicleApproved)
                                const TripNote(
                                    'Le véhicule doit être approuvé pour démarrer.'),
                              FilledButton(
                                onPressed: _changingStatus || !vehicleApproved
                                    ? null
                                    : () => _confirmStatusChange(
                                          context,
                                          action: 'Démarrer le trajet',
                                          confirmation:
                                              'Confirmer le démarrage',
                                          changeStatus: ref
                                              .read(tripRepositoryProvider)
                                              .start,
                                        ),
                                child: const Text('Démarrer le trajet'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )),
    );
  }
}
