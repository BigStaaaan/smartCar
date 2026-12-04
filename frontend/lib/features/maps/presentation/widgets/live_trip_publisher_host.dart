import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/live_trip_location_service.dart';
import '../providers/maps_provider.dart';

/// Dev4-owned lifecycle bridge for a host that already knows the active trip.
class LiveTripPublisherHost extends ConsumerStatefulWidget {
  const LiveTripPublisherHost({
    required this.tripId,
    required this.isActive,
    required this.child,
    this.onUnavailable,
    super.key,
  });

  final String tripId;
  final bool isActive;
  final Widget child;
  final ValueChanged<Object>? onUnavailable;

  @override
  ConsumerState<LiveTripPublisherHost> createState() =>
      _LiveTripPublisherHostState();
}

class _LiveTripPublisherHostState extends ConsumerState<LiveTripPublisherHost> {
  String? _startedTripId;
  LiveTripLocationService? _activeService;
  String? _stoppingTripId;

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(liveTripLocationServiceProvider(widget.tripId));
    if (widget.isActive && _startedTripId != widget.tripId) {
      _startedTripId = widget.tripId;
      _activeService = service;
      _stoppingTripId = null;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || !widget.isActive) return;
        try {
          await service.startPublishing(widget.tripId);
        } catch (error) {
          widget.onUnavailable?.call(error);
        }
      });
    } else if (!widget.isActive &&
        _startedTripId != null &&
        _stoppingTripId != _startedTripId) {
      final stoppingService = _activeService;
      _stoppingTripId = _startedTripId;
      _startedTripId = null;
      _activeService = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (stoppingService != null) unawaited(stoppingService.stop());
      });
    }
    return widget.child;
  }

  @override
  void dispose() {
    if (_startedTripId != null && _activeService != null) {
      unawaited(_activeService!.stop());
    }
    super.dispose();
  }
}
