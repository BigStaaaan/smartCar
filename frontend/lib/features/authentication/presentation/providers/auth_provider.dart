import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/auth_user.dart';
import '../../../../core/validators/email_validator.dart';
import '../../../../core/services/firebase_auth_service.dart';

class AuthState {
  final bool isLoading;
  final String? errorMessage;
  final AuthUser? user;
  final bool rememberMe;

  const AuthState({
    this.isLoading = false,
    this.errorMessage,
    this.user,
    this.rememberMe = true,
  });

  AuthState copyWith({
    bool? isLoading,
    String? errorMessage,
    AuthUser? user,
    bool? rememberMe,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      user: user ?? this.user,
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier()
      : _firebaseAuth = FirebaseAuthService(),
        _dio = Dio(BaseOptions(
          baseUrl: const String.fromEnvironment(
            'API_BASE_URL',
            defaultValue: kIsWeb
                ? 'http://127.0.0.1:3000/api/v1'
                : 'http://192.168.11.100:3000/api/v1',
          ),
          headers: {'Content-Type': 'application/json'},
        )),
        super(const AuthState());

  final FirebaseAuthService _firebaseAuth;
  final Dio _dio;

  AuthUser _authUserFromResponse(
    Map<String, dynamic> data,
    String fallbackEmail,
  ) {
    final profile = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : <String, dynamic>{};
    final driverProfile = profile['driverProfile'] is Map
        ? Map<String, dynamic>.from(profile['driverProfile'] as Map)
        : null;
    return AuthUser(
      id: (profile['firebaseUid'] ?? profile['id'] ?? '').toString(),
      email: (profile['email'] ?? fallbackEmail).toString(),
      universityEmail: profile['universityEmail']?.toString(),
      displayName:
          profile['fullName']?.toString() ?? _firebaseAuth.currentUser?.displayName,
      photoUrl: (profile['profilePhotoUrl'] ??
                  profile['photoUrl'] ??
                  profile['profile_photo_url'])
              ?.toString() ??
          _firebaseAuth.currentUser?.photoURL,
      isVerifiedStudent: profile['universityVerified'] == true,
      isUniversityVerified: profile['universityVerified'] == true,
      role: (profile['role'] ?? 'PASSENGER').toString().toUpperCase(),
      activeMode:
          (profile['activeMode'] ?? 'PASSENGER').toString().toUpperCase(),
      driverProfile: driverProfile,
      studentCardUrl: profile['studentCardUrl']?.toString(),
      verificationStatus:
          (profile['verificationStatus'] ?? 'PENDING').toString().toUpperCase(),
    );
  }

  void setRememberMe(bool value) {
    state = state.copyWith(rememberMe: value);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }

  String _authErrorMessage(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'L’adresse email saisie est invalide.';
        case 'user-disabled':
          return 'Ce compte a été désactivé. Contactez l’administration.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
        case 'invalid-login-credentials':
          return 'Email ou mot de passe incorrect.';
        case 'email-already-in-use':
          return 'Un compte existe déjà avec cette adresse email.';
        case 'weak-password':
          return 'Le mot de passe est trop faible. Utilisez au moins 8 caractères.';
        case 'too-many-requests':
          return 'Trop de tentatives. Réessayez dans quelques minutes.';
        case 'network-request-failed':
          return 'Impossible de contacter le serveur. Vérifiez votre connexion.';
        case 'popup-closed-by-user':
          return 'La fenêtre de connexion Google a été fermée.';
        case 'unauthorized-domain':
          return 'Ce domaine n’est pas autorisé pour la connexion Google.';
        default:
          return error.message?.trim().isNotEmpty == true
              ? error.message!
              : 'La connexion a échoué. Réessayez.';
      }
    }
    if (error is DioException) {
      final responseData = error.response?.data;
      if (responseData is Map && responseData['error'] is String) {
        return responseData['error'] as String;
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'Impossible de joindre le serveur SmartCar.';
      }
    }
    return 'Une erreur inattendue est survenue. Réessayez.';
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final emailError = EmailValidator.validate(email);
    if (emailError != null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: emailError,
      );
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final credential = await _firebaseAuth.signIn(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Firebase user unavailable');
      if (!user.emailVerified) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Verify your university email before continuing.',
        );
        return false;
      }

      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (idToken == null) throw Exception('Authentication token unavailable');
      await _dio.get(
        '/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );

      final authUser = AuthUser(
        id: user.uid,
        email: user.email ?? email,
        displayName: user.displayName,
        photoUrl: user.photoURL,
        isVerifiedStudent: true,
      );

      state = state.copyWith(
        isLoading: false,
        user: authUser,
      );
      return true;
    } catch (e) {
      if (e is DioException) {
        final responseData = e.response?.data;
        String message = 'Unable to reach the SmartCar server.';
        if (responseData is Map && responseData['error'] is String) {
          message = responseData['error'] as String;
        }
        state = state.copyWith(
          isLoading: false,
          errorMessage: message,
        );
        return false;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: _authErrorMessage(e),
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle({
    Map<String, String>? studentCardPayload,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final credential = await _firebaseAuth.signInWithGoogle();
      final user = credential.user;
      if (user == null) throw Exception('Firebase user unavailable');
      final googleEmailVerified = user.emailVerified ||
          credential.additionalUserInfo?.providerId == 'google.com';
      if (!googleEmailVerified) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Your Google university email must be verified.',
        );
        return false;
      }

      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (idToken == null) throw Exception('Authentication token unavailable');
      await _dio.post(
        '/auth/google',
        data: studentCardPayload ?? const <String, String>{},
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );

      final authUser = AuthUser(
        id: user.uid,
        email: user.email ?? '',
        displayName: user.displayName,
        photoUrl: user.photoURL,
        isVerifiedStudent: true,
      );

      state = state.copyWith(
        isLoading: false,
        user: authUser,
      );
      return true;
    } catch (e) {
      String message = 'Google Sign-In was cancelled or failed.';
      if (e is DioException) {
        final responseData = e.response?.data;
        if (responseData is Map && responseData['error'] is String) {
          message = responseData['error'] as String;
        } else if (e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.connectionTimeout) {
          message =
              'Unable to reach the backend. Start it with npm start on port 3000.';
        }
      } else if (e is FirebaseAuthException) {
        if (e.code == 'popup-closed-by-user') {
          message = 'Google Sign-In popup was closed.';
        } else if (e.code == 'unauthorized-domain') {
          message =
              'This web domain is not authorized in Firebase Authentication.';
        } else if (e.message != null && e.message!.isNotEmpty) {
          message = e.message!;
        }
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: message,
      );
      return false;
    }
  }

  Future<bool> signUpWithEmail({
    required String fullName,
    required String university,
    required String email,
    required String password,
    required String accountType,
    Map<String, String>? studentCardPayload,
    bool isDriver = false,
  }) async {
    final emailError = EmailValidator.validate(email, accountType: accountType);
    if (emailError != null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: emailError,
      );
      return false;
    }

    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final credential = await _firebaseAuth.createUniversityAccount(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Firebase user unavailable');
      await user.updateDisplayName(fullName);
      await user.reload();

      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (idToken == null) throw Exception('Authentication token unavailable');
      await _dio.post(
        '/auth/register',
        data: {
          'fullName': fullName,
          'university': university,
          'accountType': accountType,
          ...?studentCardPayload,
        },
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );

      final authUser = AuthUser(
        id: user.uid,
        email: user.email ?? email,
        displayName: fullName,
        isVerifiedStudent: true,
      );

      state = state.copyWith(
        isLoading: false,
        user: authUser,
      );
      return true;
    } catch (e) {
      String message = _authErrorMessage(e);
      if (e is DioException) {
        final responseData = e.response?.data;
        if (responseData is Map && responseData['error'] is String) {
          message = responseData['error'] as String;
        } else if (e.type == DioExceptionType.connectionError) {
          message =
              'Cannot connect to the SmartCar backend. Check API_BASE_URL and backend availability.';
        } else if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          message = 'The backend did not respond on port 3000.';
        } else {
          message = 'Backend request failed: ${e.message ?? e.type.name}';
        }
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: message,
      );
      return false;
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    try {
      await _firebaseAuth.sendPasswordReset(email);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> refreshProfile() async {
    try {
      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (idToken == null) return false;
      final response = await _dio.get(
        '/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final firebaseUser = _firebaseAuth.currentUser;
      final authUser = _authUserFromResponse(
        data,
        firebaseUser?.email ?? state.user?.email ?? '',
      );
      state = state.copyWith(isLoading: false, errorMessage: null, user: authUser);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('smartcar_active_mode', authUser.activeMode);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _dioErrorMessage(e, 'Unable to load your profile.'),
      );
      return false;
    }
  }

  Future<bool> verifyUniversity() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (idToken == null) throw Exception('Authentication token unavailable');
      final response = await _dio.post(
        '/auth/verify-university',
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final authUser = _authUserFromResponse(
        data,
        state.user?.email ?? _firebaseAuth.currentUser?.email ?? '',
      );
      state = state.copyWith(isLoading: false, errorMessage: null, user: authUser);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _dioErrorMessage(
          e,
          'University verification could not be completed.',
        ),
      );
      return false;
    }
  }

  Future<bool> activateDriver(Map<String, dynamic> driverProfile) async {
    final accountId = state.user?.id;
    if (accountId == null) return false;
    bool sameAccount() => mounted && state.user?.id == accountId;
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (!sameAccount()) return false;
      if (idToken == null) throw Exception('Authentication token unavailable');
      final response = await _dio.post(
        '/auth/driver/activate',
        data: driverProfile,
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );
      if (!sameAccount()) return false;
      final data = Map<String, dynamic>.from(response.data as Map);
      final authUser = _authUserFromResponse(
        data,
        state.user?.email ?? _firebaseAuth.currentUser?.email ?? '',
      );
      state = state.copyWith(isLoading: false, errorMessage: null, user: authUser);

      final prefs = await SharedPreferences.getInstance();
      if (!sameAccount()) return false;
      await prefs.setString('smartcar_active_mode', 'DRIVER');
      return true;
    } catch (e) {
      if (!sameAccount()) return false;
      state = state.copyWith(
        isLoading: false,
        errorMessage: _dioErrorMessage(
          e,
          'Driver Mode could not be activated.',
        ),
      );
      return false;
    }
  }

  Future<bool> switchMode(String activeMode) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final idToken = await _firebaseAuth.getIdToken(forceRefresh: true);
      if (idToken == null) throw Exception('Authentication token unavailable');
      final response = await _dio.put(
        '/auth/mode',
        data: {'activeMode': activeMode},
        options: Options(headers: {'Authorization': 'Bearer $idToken'}),
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final authUser = _authUserFromResponse(
        data,
        state.user?.email ?? _firebaseAuth.currentUser?.email ?? '',
      );
      state = state.copyWith(isLoading: false, errorMessage: null, user: authUser);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('smartcar_active_mode', authUser.activeMode);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _dioErrorMessage(e, 'Unable to switch mode.'),
      );
      return false;
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('smartcar_active_mode');
    state = const AuthState();
  }

  String _dioErrorMessage(Object error, String fallback) {
    if (error is DioException) {
      final responseData = error.response?.data;
      if (responseData is Map && responseData['error'] is String) {
        return responseData['error'] as String;
      }
    }
    return fallback;
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
