import 'dart:typed_data';

typedef VehicleInput = ({
  String make,
  String model,
  String color,
  int? year,
  String registrationNumber,
  int passengerCapacity,
  Uint8List? photo,
  Uint8List? registrationPhoto,
});

enum VehicleDocumentKind {
  registrationFront('Carte grise recto'),
  registrationBack('Carte grise verso'),
  licenseFront('Permis de conduire recto'),
  licenseBack('Permis de conduire verso'),
  insurance('Attestation d’assurance'),
  technicalInspection('Contrôle technique');

  const VehicleDocumentKind(this.label);
  final String label;
  bool get requiredForSubmission => this != technicalInspection;
}

enum VehicleVerificationStatus { pending, approved, rejected }

class Vehicle {
  const Vehicle({
    required this.id,
    required this.details,
    this.verificationStatus,
    this.rejectionReason,
    this.documentKinds = const [],
  });

  final String id;
  final VehicleInput details;
  final VehicleVerificationStatus? verificationStatus;
  final String? rejectionReason;
  final List<VehicleDocumentKind> documentKinds;

  String get name => '${details.make} ${details.model}';
}

abstract interface class VehicleRepository {
  Future<List<Vehicle>> list();
  Future<Vehicle> getById(String id);
  Future<Vehicle> save(VehicleInput details,
      {String? id, Map<VehicleDocumentKind, Uint8List> documents = const {}});
  Future<Uint8List> readDocument(String id, VehicleDocumentKind kind);
  Future<void> delete(String id);
}
