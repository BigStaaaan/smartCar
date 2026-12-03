const requiredVehicleDocuments = [
  'registrationFront', 'registrationBack', 'licenseFront', 'licenseBack', 'insurance',
];
const vehicleDocumentKinds = [...requiredVehicleDocuments, 'technicalInspection'];

module.exports = { requiredVehicleDocuments, vehicleDocumentKinds };
