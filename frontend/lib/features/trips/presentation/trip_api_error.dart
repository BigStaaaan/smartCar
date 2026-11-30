import 'package:dio/dio.dart';

String tripApiErrorMessage(Object error, String fallback) {
  if (error is! DioException) return fallback;
  switch (error.response?.statusCode) {
    case 400:
      return 'Le serveur a refusé les informations du trajet. Vérifiez les champs.';
    case 401:
      return 'Session expirée. Reconnectez-vous à SmartCar.';
    case 403:
      return 'Votre compte ne peut pas effectuer cette action.';
    case 404:
      return 'Ce trajet ou le véhicule associé est indisponible.';
    case 409:
      final data = error.response?.data;
      if (data is Map && data['error'] == 'Vehicle must be approved') {
        return 'Le véhicule doit être approuvé pour effectuer cette action.';
      }
      return 'Le trajet a changé ou cette action n’est plus possible. Actualisez puis réessayez.';
  }
  return switch (error.type) {
    DioExceptionType.connectionError ||
    DioExceptionType.connectionTimeout ||
    DioExceptionType.receiveTimeout ||
    DioExceptionType.sendTimeout =>
      'Connexion au serveur impossible. Vérifiez votre connexion puis réessayez.',
    _ => fallback,
  };
}
