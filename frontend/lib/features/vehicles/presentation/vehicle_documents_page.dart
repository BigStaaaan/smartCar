import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/theme/app_typography.dart';
import '../domain/vehicle.dart';
import 'vehicle_images.dart';
import 'vehicle_provider.dart';
import 'vehicle_theme.dart';

class VehicleDocumentsPage extends ConsumerStatefulWidget {
  const VehicleDocumentsPage({
    super.key,
    required this.vehicle,
    required this.isCurrentAccount,
  });

  final VehicleInput vehicle;
  final bool Function() isCurrentAccount;

  @override
  ConsumerState<VehicleDocumentsPage> createState() =>
      _VehicleDocumentsPageState();
}

class _VehicleDocumentsPageState extends ConsumerState<VehicleDocumentsPage> {
  final _documents = <VehicleDocumentKind, Uint8List>{};
  VehicleDocumentKind? _picking;
  bool _sending = false;
  Vehicle? _saved;
  String? _error;

  bool get _busy => _sending || _picking != null;

  Future<void> _pick(VehicleDocumentKind kind, ImageSource source) async {
    if (_busy) return;
    setState(() {
      _picking = kind;
      _error = null;
    });
    try {
      final bytes = await ref.read(vehicleImagePickerProvider)(source,
          maxDimension: 2000);
      if (bytes == null || !mounted) return;
      if (bytes.lengthInBytes > 2 * 1024 * 1024) {
        setState(() => _error = 'Choisissez une image de 2 Mio maximum.');
      } else {
        setState(() => _documents[kind] = bytes);
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _error = error.code.toLowerCase().contains('access')
            ? 'Autorisez l’accès à la caméra ou à vos photos dans les réglages.'
            : 'Impossible de récupérer cette image. Réessayez.');
      }
    } catch (_) {
      if (mounted) {
        setState(
            () => _error = 'Impossible de récupérer cette image. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _picking = null);
    }
  }

  Future<void> _send() async {
    if (_busy) return;
    if (!widget.isCurrentAccount()) {
      setState(() => _error = 'Le compte a changé. Revenez à l’accueil.');
      return;
    }
    if (VehicleDocumentKind.values.any((kind) =>
        kind.requiredForSubmission && !_documents.containsKey(kind))) {
      setState(() =>
          _error = 'Ajoutez tous les documents obligatoires avant l’envoi.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final saved = await ref.read(vehiclesProvider.notifier).save(
            widget.vehicle,
            documents: Map.unmodifiable(_documents),
          );
      if (mounted && widget.isCurrentAccount()) {
        setState(() => _saved = saved);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Envoi impossible. Vos images sont conservées ici. Réessayez.');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _documentCard(VehicleDocumentKind kind) {
    final bytes = _documents[kind];
    return DriverCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DriverIconTile(bytes == null
                  ? Icons.description_outlined
                  : Icons.task_alt_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kind.label, style: AppTypography.headlineSm),
                    Text(
                      bytes != null
                          ? 'Document ajouté'
                          : kind.requiredForSubmission
                              ? 'Obligatoire · manquant'
                              : 'Si applicable',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_picking == kind) const LinearProgressIndicator(),
          if (bytes != null) ...[
            const SizedBox(height: 8),
            SizedBox(
                height: 132,
                child: VehicleImagePreview(
                    bytes: bytes, label: kind.label, expandable: true)),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _pick(kind, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Caméra'),
              ),
              OutlinedButton.icon(
                onPressed:
                    _busy ? null : () => _pick(kind, ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(bytes == null ? 'Importer' : 'Remplacer'),
              ),
              if (bytes != null)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() => _documents.remove(kind)),
                  child: const Text('Supprimer'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _documentPair(
      String title, VehicleDocumentKind front, VehicleDocumentKind back) {
    return DriverCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.headlineSm),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _compactDocument(front, 'Recto')),
              const SizedBox(width: 8),
              Expanded(child: _compactDocument(back, 'Verso')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _compactDocument(VehicleDocumentKind kind, String title) {
    final bytes = _documents[kind];
    return Container(
      key: ValueKey(kind),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
      decoration: BoxDecoration(
        color: driverSurface,
        border: Border.all(color: driverOutline),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTypography.labelMd),
          Text(
              bytes != null
                  ? 'Document ajouté'
                  : kind.requiredForSubmission
                      ? 'Manquant · obligatoire'
                      : 'Si applicable',
              style: AppTypography.caption),
          if (_picking == kind) const LinearProgressIndicator(),
          if (bytes != null)
            SizedBox(
                height: 56,
                child: VehicleImagePreview(
                  bytes: bytes,
                  label: kind.label,
                  expandable: true,
                  fit: BoxFit.cover,
                )),
          Wrap(
            children: [
              IconButton(
                tooltip: 'Caméra · ${kind.label}',
                visualDensity: VisualDensity.compact,
                onPressed: _busy ? null : () => _pick(kind, ImageSource.camera),
                icon: const Icon(Icons.photo_camera_outlined,
                    color: driverAccent, size: 20),
              ),
              IconButton(
                tooltip: bytes == null
                    ? 'Importer · ${kind.label}'
                    : 'Remplacer · ${kind.label}',
                visualDensity: VisualDensity.compact,
                onPressed:
                    _busy ? null : () => _pick(kind, ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined,
                    color: driverAccent, size: 20),
              ),
              if (bytes != null)
                IconButton(
                  tooltip: 'Supprimer · ${kind.label}',
                  visualDensity: VisualDensity.compact,
                  onPressed: _busy
                      ? null
                      : () => setState(() => _documents.remove(kind)),
                  icon: const Icon(Icons.delete_outline,
                      color: driverError, size: 20),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    return PopScope(
      canPop: !_busy,
      child: Theme(
        data: driverTheme(),
        child: Scaffold(
          appBar: AppBar(
            title: Text(
                saved == null ? 'Documents du véhicule' : 'Dossier envoyé'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(driverPageMargin),
              children: [
                if (saved == null) ...[
                  DriverCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Étape 2 sur 2 · Justificatifs',
                            style: AppTypography.headlineSm),
                        const SizedBox(height: 6),
                        const Text(
                            'Ajoutez des photos lisibles de chaque document.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: driverSectionGap),
                  _documentPair(
                      'Carte grise',
                      VehicleDocumentKind.registrationFront,
                      VehicleDocumentKind.registrationBack),
                  const SizedBox(height: driverSectionGap),
                  _documentPair(
                      'Permis de conduire',
                      VehicleDocumentKind.licenseFront,
                      VehicleDocumentKind.licenseBack),
                  const SizedBox(height: driverSectionGap),
                  for (final kind in VehicleDocumentKind.values.skip(4)) ...[
                    _documentCard(kind),
                    const SizedBox(height: driverSectionGap),
                  ],
                ] else
                  const DriverCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                            child: DriverIconTile(
                                Icons.mark_email_read_outlined,
                                size: 56)),
                        SizedBox(height: 16),
                        Text(
                            'Votre dossier a été transmis pour validation administrative.',
                            textAlign: TextAlign.center),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.all(driverPageMargin),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error case final message?)
                  Text(message, style: const TextStyle(color: driverError)),
                if (_sending) const LinearProgressIndicator(),
                FilledButton(
                  onPressed: _busy
                      ? null
                      : saved == null
                          ? _send
                          : () => Navigator.pop(context, saved),
                  child: Text(
                      saved == null ? 'Envoyer pour validation' : 'Continuer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
