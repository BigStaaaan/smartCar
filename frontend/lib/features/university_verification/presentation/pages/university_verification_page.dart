import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../shared/widgets/smartcar_logo.dart';
import '../../../onboarding/presentation/pages/onboarding_page.dart';
import '../../../home/presentation/pages/home_page.dart';

class UniversityVerificationPage extends StatefulWidget {
  const UniversityVerificationPage({super.key});

  @override
  State<UniversityVerificationPage> createState() =>
      _UniversityVerificationPageState();
}

class _UniversityVerificationPageState
    extends State<UniversityVerificationPage> {
  final _formKey = GlobalKey<FormState>();
  final _universityEmailController = TextEditingController();
  final _verificationCodeController = TextEditingController();

  static const List<String> _uizFaculties = [
    'Faculté des Sciences d’Agadir',
    'Faculté des Lettres et des Sciences Humaines d’Agadir',
    'Faculté des Sciences Juridiques, Économiques et Sociales d’Agadir',
    'Faculté de Médecine et de Pharmacie d’Agadir',
    'École Supérieure de Technologie d’Agadir',
    'École Nationale des Sciences Appliquées d’Agadir',
    'École Nationale de Commerce et de Gestion d’Agadir',
    'École Supérieure de l’Éducation et de la Formation d’Agadir',
  ];

  String _accountType = 'student';
  String _selectedFaculty = _uizFaculties.first;
  XFile? _card;
  Uint8List? _cardBytes;
  XFile? _profilePhoto;
  Uint8List? _profilePhotoBytes;
  bool _loading = false;
  bool _isEditingDeclined = false;
  bool _codeSent = false;
  bool _universityEmailVerified = false;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;
  Timer? _statusPollTimer;
  String? _error;
  Map<String, dynamic>? _status;

  String get _baseUrl => const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: kIsWeb
            ? 'http://127.0.0.1:3000/api/v1'
            : 'http://192.168.11.100:3000/api/v1',
      );

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _statusPollTimer?.cancel();
    _universityEmailController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  void _syncPollingTimer(String flowState) {
    if (flowState == 'pending') {
      _statusPollTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
        if (mounted && !_loading) {
          _loadInitialData(silent: true);
        }
      });
    } else {
      _statusPollTimer?.cancel();
      _statusPollTimer = null;
    }
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<Dio> _dio() async {
    final token =
        await FirebaseAuth.instance.currentUser?.getIdToken(true);
    return Dio(BaseOptions(
      baseUrl: _baseUrl,
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    ));
  }

  Future<void> _loadInitialData({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final dio = await _dio();
      final res = await dio.get('/verification/status');
      final reqData = res.data['request'];
      if (!mounted) return;
      setState(() {
        _status = reqData is Map ? Map<String, dynamic>.from(reqData) : null;
        final flowState = _flowState();
        _syncPollingTimer(flowState);
        _codeSent = flowState == 'university_email_verification_required';
        _universityEmailVerified =
            _isUniversityRegistrationEmail() ||
                flowState == 'profile_completion_required' ||
                (_status?['verifiedUniversityEmail'] != null &&
                    !_codeSent &&
                    flowState != 'university_email_required');
        final existingEmail = _status?['verifiedUniversityEmail']?.toString() ??
            _status?['pendingUniversityEmail']?.toString() ??
            _status?['universityEmail']?.toString();
        if (existingEmail != null && existingEmail.isNotEmpty) {
          _universityEmailController.text = existingEmail;
        }
        _error = null;
      });
    } catch (_) {
      if (!silent && mounted) {
        setState(() => _error = 'Impossible de charger votre profil.');
      }
    } finally {
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  bool _isUniversityRegistrationEmail() {
    return _status?['isUniversityRegistrationEmail'] == true;
  }

  String _flowState() {
    return _status?['flowState']?.toString().toLowerCase() ?? 'not_submitted';
  }

  Future<void> _pickImage({
    required bool isProfilePhoto,
    required ImageSource source,
  }) async {
    final file = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.lengthInBytes > 5 * 1024 * 1024) {
      setState(() => _error = 'Le fichier doit faire moins de 5 Mo.');
      return;
    }
    setState(() {
      if (isProfilePhoto) {
        _profilePhoto = file;
        _profilePhotoBytes = bytes;
      } else {
        _card = file;
        _cardBytes = bytes;
      }
      _error = null;
    });
  }

  Future<void> _sendUniversityEmailCode() async {
    final email = _universityEmailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Veuillez saisir une adresse e-mail universitaire valide.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = await _dio();
      await dio.post('/verification/university-email/request', data: {
        'universityEmail': email,
      });
      _startCooldown();
      setState(() => _codeSent = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Code de vérification envoyé à votre e-mail universitaire.'),
          ),
        );
      }
    } on DioException catch (e) {
      final data = e.response?.data;
      setState(() {
        _error = data is Map && data['error'] is String
            ? data['error'] as String
            : 'Impossible d\'envoyer le code de vérification.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmUniversityEmailCode() async {
    final code = _verificationCodeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Veuillez saisir le code de vérification.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = await _dio();
      await dio.post('/verification/university-email/confirm', data: {'code': code});
      setState(() {
        _universityEmailVerified = true;
        _codeSent = false;
      });
      await _loadInitialData();
    } on DioException catch (e) {
      final data = e.response?.data;
      setState(() {
        _error = data is Map && data['error'] is String
            ? data['error'] as String
            : 'Code de vérification invalide.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _canSubmit {
    final emailOk = _isUniversityRegistrationEmail() || _universityEmailVerified;
    return emailOk && _card != null && _profilePhoto != null && !_loading;
  }

  double get _progressValue {
    final isCaseB = _isUniversityRegistrationEmail();
    if (isCaseB) {
      double p = 0.2;
      if (_card != null) p += 0.4;
      if (_profilePhoto != null) p += 0.4;
      return p;
    }
    double p = 0.1;
    if (_universityEmailVerified) p += 0.3;
    if (_card != null) p += 0.3;
    if (_profilePhoto != null) p += 0.3;
    return p;
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = await _dio();
      final matched = _status?['matchedUniversity'];
      final form = FormData.fromMap({
        'accountType': _accountType,
        'university': matched is Map && matched['name'] != null
            ? matched['name']
            : 'Université Ibn Zohr (UIZ)',
        if (matched is Map && matched['id'] != null) 'universityId': matched['id'],
        'faculty': _selectedFaculty,
        if (_universityEmailController.text.trim().isNotEmpty)
          'universityEmail': _universityEmailController.text.trim(),
        'studentCard': kIsWeb
            ? MultipartFile.fromBytes(_cardBytes!, filename: _card!.name)
            : await MultipartFile.fromFile(_card!.path, filename: _card!.name),
        'profilePhoto': kIsWeb
            ? MultipartFile.fromBytes(_profilePhotoBytes!, filename: _profilePhoto!.name)
            : await MultipartFile.fromFile(_profilePhoto!.path, filename: _profilePhoto!.name),
      });
      await dio.post('/verification/request', data: form);
      _isEditingDeclined = false;
      await _loadInitialData();
    } on DioException catch (error) {
      final data = error.response?.data;
      setState(() {
        _error = data is Map && data['error'] is String
            ? data['error'] as String
            : 'Impossible d\'envoyer la demande de vérification.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const OnboardingPage()),
        (_) => false,
      );
    }
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFDAD8E3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1F1FD1),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      );

  InputDecoration _kineticInputDecoration({
    required String hint,
    required IconData icon,
    String? label,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9A9AAA)),
      filled: true,
      fillColor: Colors.white,
      prefixIcon: Icon(icon, color: const Color(0xFF6B6B7B)),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFDAD8E3)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFDAD8E3)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF8C8CF5), width: 1.5),
      ),
    );
  }

  ButtonStyle get _primaryPillStyle => FilledButton.styleFrom(
        backgroundColor: const Color(0xFF1F1FD1),
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: const StadiumBorder(),
        textStyle: AppTypography.labelMd,
        elevation: 0,
      );

  ButtonStyle get _secondaryPillStyle => OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0D0D12),
        minimumSize: const Size.fromHeight(48),
        side: const BorderSide(color: Color(0xFFDAD8E3)),
        shape: const StadiumBorder(),
        textStyle: AppTypography.labelMd,
      );

  Widget _buildUniversityEmailCard() {
    final isPrimaryUni = _isUniversityRegistrationEmail();
    final isVerified = isPrimaryUni
        ? (FirebaseAuth.instance.currentUser?.emailVerified == true ||
            _flowState() != 'email_verification_required')
        : _universityEmailVerified;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.alternate_email_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text('E-mail universitaire', style: AppTypography.headlineSm)),
              if (isVerified)
                const Chip(
                  label: Text('Vérifié', style: TextStyle(color: Colors.white, fontSize: 12)),
                  backgroundColor: Colors.green,
                  padding: EdgeInsets.zero,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isPrimaryUni
                ? (isVerified
                    ? 'Votre adresse e-mail universitaire d\'inscription est vérifiée.'
                    : 'Veuillez vérifier votre adresse e-mail à l\'aide du lien envoyé par Firebase, puis actualisez.')
                : 'Saisissez votre adresse e-mail universitaire officielle. Nous vous enverrons un code de vérification pour confirmer votre appartenance.',
            style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _universityEmailController,
            enabled: !isPrimaryUni && !_universityEmailVerified,
            keyboardType: TextInputType.emailAddress,
            decoration: _kineticInputDecoration(
              hint: 'prenom.nom@university.edu',
              icon: Icons.school_outlined,
            ),
          ),
          if (isPrimaryUni && !isVerified) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _loading
                  ? null
                  : () async {
                      await FirebaseAuth.instance.currentUser?.reload();
                      await _loadInitialData();
                    },
              style: _primaryPillStyle,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualiser la vérification'),
            ),
          ] else if (!isPrimaryUni && !_universityEmailVerified) ...[
            const SizedBox(height: 12),
            if (_error != null) ...[
              Text(_error!, style: AppTypography.bodySm.copyWith(color: AppColors.error)),
              const SizedBox(height: 8),
            ],
            if (!_codeSent)
              FilledButton.icon(
                onPressed: _loading ? null : _sendUniversityEmailCode,
                style: _primaryPillStyle,
                icon: const Icon(Icons.send_rounded),
                label: const Text('Vérifier l\'e-mail universitaire'),
              )
            else ...[
              TextFormField(
                controller: _verificationCodeController,
                keyboardType: TextInputType.number,
                decoration: _kineticInputDecoration(
                  label: 'Code de vérification',
                  hint: '123456',
                  icon: Icons.pin_outlined,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _loading ? null : _confirmUniversityEmailCode,
                      style: _primaryPillStyle,
                      child: const Text('Confirmer le code'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: (_loading || _resendCooldown > 0)
                        ? null
                        : _sendUniversityEmailCode,
                    child: Text(
                      _resendCooldown > 0
                          ? 'Renvoyer (${_resendCooldown}s)'
                          : 'Renvoyer',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildStudentCardSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.badge_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text('Carte d\'étudiant', style: AppTypography.headlineSm)),
              if (_card != null)
                IconButton(
                  onPressed: () => setState(() {
                    _card = null;
                    _cardBytes = null;
                  }),
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  tooltip: 'Supprimer',
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Importez une photo claire de votre carte d\'étudiant valide (JPG, PNG, WEBP - max 5 Mo).',
            style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (_cardBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: kIsWeb
                  ? Image.memory(_cardBytes!, height: 160, fit: BoxFit.cover)
                  : Image.file(File(_card!.path), height: 160, fit: BoxFit.cover),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _pickImage(isProfilePhoto: false, source: ImageSource.gallery),
                  icon: const Icon(Icons.upload_rounded),
                  label: Text(_card == null ? 'Importer la carte' : 'Remplacer'),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _pickImage(isProfilePhoto: false, source: ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Caméra'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePhotoSection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.account_circle_outlined, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text('Photo de profil', style: AppTypography.headlineSm)),
              if (_profilePhoto != null)
                IconButton(
                  onPressed: () => setState(() {
                    _profilePhoto = null;
                    _profilePhotoBytes = null;
                  }),
                  icon: const Icon(Icons.delete_outline, color: AppColors.error),
                  tooltip: 'Supprimer',
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Ajoutez une photo de profil pour que les autres membres universitaires vérifiés puissent vous reconnaître.',
            style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: AppColors.primaryFixed,
              backgroundImage: _profilePhotoBytes != null
                  ? MemoryImage(_profilePhotoBytes!)
                  : null,
              child: _profilePhotoBytes == null
                  ? const Icon(Icons.person_rounded, size: 44, color: AppColors.primary)
                  : null,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loading
                      ? null
                      : () => _pickImage(isProfilePhoto: true, source: ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(_profilePhoto == null ? 'Choisir une photo' : 'Remplacer'),
                ),
              ),
              if (!kIsWeb) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _pickImage(isProfilePhoto: true, source: ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Caméra'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionForm() {
    final isCaseA = !_isUniversityRegistrationEmail();
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Complete Your Profile', style: AppTypography.headlineMd),
          const SizedBox(height: 6),
          Text(
            'Quelques étapes supplémentaires pour vérifier votre identité universitaire et rejoindre la communauté SmartCar.',
            style: AppTypography.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _progressValue,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.7),
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F1FA),
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: const Color(0xFFDAD8E3)),
            ),
            child: Row(
              children: [
                _buildAccountTypePill(
                  value: 'student',
                  icon: Icons.school_rounded,
                  title: 'Étudiant',
                  subtitle: '(Student)',
                ),
                _buildAccountTypePill(
                  value: 'staff',
                  icon: Icons.badge_rounded,
                  title: 'Personnel',
                  subtitle: '(Staff)',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildUniversityEmailCard(),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.account_balance_outlined, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Établissement — Université Ibn Zohr',
                        style: AppTypography.headlineSm,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Sélectionnez votre faculté ou école au sein de l’Université Ibn Zohr.',
                  style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedFaculty,
                  isExpanded: true,
                  decoration: _kineticInputDecoration(
                    hint: 'Choisir votre établissement',
                    icon: Icons.school_outlined,
                  ),
                  items: _uizFaculties
                      .map(
                        (f) => DropdownMenuItem<String>(
                          value: f,
                          child: Text(f, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: _loading
                      ? null
                      : (val) {
                          if (val != null) setState(() => _selectedFaculty = val);
                        },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildStudentCardSection(),
          const SizedBox(height: 16),
          _buildProfilePhotoSection(),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Vos informations et documents universitaires sont privés et seront uniquement consultés par l\'équipe de vérification SmartCar.',
                    style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: AppTypography.bodySm.copyWith(color: AppColors.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _canSubmit ? _submit : null,
            style: _primaryPillStyle,
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Soumettre la vérification'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountTypePill({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _accountType == value;
    return Expanded(
      child: GestureDetector(
        onTap: _loading ? null : () => setState(() => _accountType = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF1F1FD1) : Colors.transparent,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : const Color(0xFF464552),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: RichText(
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: AppTypography.labelSm.copyWith(
                      color: selected ? Colors.white : const Color(0xFF0D0D12),
                    ),
                    children: [
                      TextSpan(
                        text: '$title ',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(
                        text: subtitle,
                        style: TextStyle(
                          fontWeight: FontWeight.w400,
                          color: selected
                              ? Colors.white.withValues(alpha: 0.85)
                              : const Color(0xFF6B6B7B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timelineRow({
    required IconData icon,
    required Color color,
    required String label,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySm.copyWith(color: const Color(0xFF0D0D12)),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBanner(String status) {
    if (status == 'pending') {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: _cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFC9C9F7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  color: Color(0xFF1F1FD1),
                  size: 34,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFC9C9F7),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  'En attente d’examen',
                  style: AppTypography.labelSm.copyWith(color: const Color(0xFF1F1FD1)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Vérification en cours',
              style: AppTypography.headlineMd.copyWith(color: const Color(0xFF0D0D12)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Votre profil a été complété avec succès. Notre équipe Support examine actuellement vos informations et vos documents universitaires.',
              style: AppTypography.bodyMd.copyWith(color: const Color(0xFF6B6B7B)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F5FD),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFDAD8E3)),
              ),
              child: Column(
                children: [
                  _timelineRow(
                    icon: Icons.check_circle_rounded,
                    color: Colors.green,
                    label: 'Adresse e-mail universitaire vérifiée',
                  ),
                  const SizedBox(height: 10),
                  _timelineRow(
                    icon: Icons.check_circle_rounded,
                    color: Colors.green,
                    label: 'Carte & photo de profil envoyées',
                  ),
                  const SizedBox(height: 10),
                  _timelineRow(
                    icon: Icons.radio_button_checked_rounded,
                    color: const Color(0xFF8C8CF5),
                    label: 'Validation manuelle par le Support',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _loading ? null : _loadInitialData,
              style: _primaryPillStyle,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Actualiser le statut'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _logout,
              style: _secondaryPillStyle,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Se déconnecter'),
            ),
          ],
        ),
      );
    }

    if (status == 'approved') {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: _cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_rounded, color: Colors.green, size: 30),
                const SizedBox(width: 12),
                Expanded(child: Text('Identité vérifiée', style: AppTypography.headlineSm)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Félicitations ! Votre identité universitaire a été vérifiée. Vous pouvez maintenant accéder à toutes les fonctionnalités de SmartCar.',
              style: AppTypography.bodyMd,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const HomePage()),
                (_) => false,
              ),
              style: _primaryPillStyle,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Accéder à SmartCar'),
            ),
          ],
        ),
      );
    }

    final reason = _status?['rejectionReason']?.toString() ?? 'Document non conforme.';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 30),
              const SizedBox(width: 12),
              Expanded(child: Text('Demande refusée', style: AppTypography.headlineSm)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Votre demande de vérification n\'a pas été acceptée. Consultez le motif du refus, corrigez vos informations et soumettez une nouvelle demande.',
            style: AppTypography.bodyMd,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.errorContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text('Motif : $reason', style: AppTypography.bodyMd.copyWith(color: AppColors.error)),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: () => setState(() => _isEditingDeclined = true),
                style: _primaryPillStyle,
                icon: const Icon(Icons.edit),
                label: const Text('Corriger mes informations'),
              ),
              TextButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Se déconnecter'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final flowState = _flowState();
    final isTerminalStatus =
        flowState == 'pending' || flowState == 'approved' || (flowState == 'declined' && !_isEditingDeclined);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFB7ACEB),
              Color(0xFFE6E1F8),
              Color(0xFFF7F5FD),
            ],
          ),
        ),
        child: SafeArea(
          child: _loading && _status == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const SmartCarLogo(
                                variant: SmartCarLogoVariant.horizontal,
                                symbolSize: 28,
                                wordmarkFontSize: 20,
                              ),
                              IconButton(
                                onPressed: _logout,
                                icon: const Icon(Icons.logout),
                                tooltip: 'Se déconnecter',
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          isTerminalStatus
                              ? _buildStatusBanner(flowState)
                              : _buildCompletionForm(),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
