import 'dart:async';

import 'package:tibi/controller/apps/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/user_model.dart';
import '../../helpers/storage/local_storage.dart';
import '../../helpers/utils/app_snackbar.dart';
import '../../helpers/services/auth_services.dart';

class LoginController extends GetxController {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();

  RxBool isLoading = false.obs;
  final RxInt lockoutRemainingSeconds = 0.obs;
  bool showPassword = false;
  bool isChecked = false;
  Timer? _lockoutTimer;

  // Erreurs API par champ — lues par les validators des TextFormField
  var emailError = Rx<String?>(null);
  var passwordError = Rx<String?>(null);

  @override
  void onInit() {
    super.onInit();
    _updateLockoutCountdown();
  }

  void onChangeShowPassword() {
    showPassword = !showPassword;
    update();
  }

  void onChangeCheckBox(bool? value) {
    isChecked = value ?? false;
    update();
  }

  Future<void> onLogin() async {
    if (lockoutRemainingSeconds.value > 0) {
      _showLockoutMessage();
      return;
    }

    // Réinitialiser les erreurs API avant chaque tentative
    emailError.value = null;
    passwordError.value = null;

    if (!formKey.currentState!.validate()) return;
    isLoading.value = true;
    try {
      final Map<String, dynamic> credentials = {
        "loginInfo": email.text.trim(),
        "password": password.text,
      };

      final response = await AuthService.loginUser(credentials);
      if (response != null && response['success'] == true) {
        await LocalStorage.clearLoginAttempts();
        _lockoutTimer?.cancel();
        lockoutRemainingSeconds.value = 0;
        final apiData = response['data'];
        final String accessToken = apiData['tokens']['accessToken'];
        final String? refreshToken = apiData['tokens']['refreshToken'];
        final session = Get.find<SessionController>();
        await LocalStorage.setAuthToken(accessToken);
        if (refreshToken != null && refreshToken.isNotEmpty) {
          await LocalStorage.setRefreshToken(refreshToken);
        }
        final profileRes = await session.dio.get('/users/me');
        UserModel loggedInUser;
        if (profileRes.statusCode == 200 &&
            profileRes.data['success'] == true) {
          loggedInUser = UserModel.fromJson(profileRes.data['data']);
        } else {
          // Fallback sur les données du login — user est dans data.user
          loggedInUser = UserModel.fromJson(apiData['user'] ?? apiData);
        }
        await LocalStorage.setUserID(loggedInUser.id);
        await LocalStorage.setEmail(loggedInUser.email);
        String fullName =
            "${loggedInUser.firstName} ${loggedInUser.lastName}".trim();
        await LocalStorage.setUserName(
            fullName.isEmpty ? "Apprenant" : fullName);
        await LocalStorage.setAlwaysLoggedIn(isChecked);
        await LocalStorage.clearPendingLoginCredentials();
        session.updateUser(loggedInUser, accessToken);
        isLoading.value = false;
        await Future.delayed(const Duration(milliseconds: 100));
        bool hasLanguage = loggedInUser.selectedLanguageId != null &&
            loggedInUser.selectedLanguageId!.isNotEmpty;
        bool hasLevel = loggedInUser.selectedLevelId != null &&
            loggedInUser.selectedLevelId!.isNotEmpty;
        if (hasLanguage && hasLevel) {
          Get.offAllNamed('/HomeScreen');
        } else if (hasLanguage) {
          Get.offAllNamed('/selection');
        } else {
          Get.offAllNamed('/bienvenue');
        }
      } else if (response != null) {
        // Erreur API avec message — on identifie quel champ est en cause
        isLoading.value = false;
        if (response['_httpStatusCode'] == 429) {
          await _handleRateLimitedLogin(response);
          return;
        } else if (response['_httpStatusCode'] == 401) {
          await _recordFailedLogin();
        }
        _applyFieldErrors(response['message']?.toString() ?? '');
      } else {
        // Pas de réponse du serveur — erreur réseau
        isLoading.value = false;
        appSnackbar(
            heading: "Erreur",
            message:
                "Connexion impossible. Vérifiez votre connexion internet.");
      }
    } catch (e) {
      isLoading.value = false;
      appSnackbar(
          heading: "Erreur", message: "Problème de connexion au serveur.");
    }
  }

  Future<void> _recordFailedLogin() async {
    final attempts = LocalStorage.getLoginFailedAttempts() + 1;
    await LocalStorage.setLoginFailedAttempts(attempts);
    if (attempts > LocalStorage.maxLoginFailedAttempts) {
      final lockoutUntil = DateTime.now().add(
        LocalStorage.loginLockoutDuration,
      );
      await LocalStorage.setLoginLockoutUntil(lockoutUntil);
      _startLockoutCountdown(lockoutUntil);
      _showLockoutMessage();
    }
  }

  Future<void> _handleRateLimitedLogin(Map<String, dynamic> response) async {
    final serverMessage =
        (response['error'] ?? response['message'])?.toString();
    final retryAfterSeconds =
        int.tryParse(response['_retryAfterSeconds']?.toString() ?? '');
    final minutesMatch = serverMessage == null
        ? null
        : RegExp(r'(\d+)\s+minutes?', caseSensitive: false)
            .firstMatch(serverMessage);
    final retryDuration = retryAfterSeconds != null && retryAfterSeconds > 0
        ? Duration(seconds: retryAfterSeconds)
        : minutesMatch != null
            ? Duration(minutes: int.parse(minutesMatch.group(1)!))
            : null;

    if (retryDuration != null) {
      final lockoutUntil = DateTime.now().add(retryDuration);
      await LocalStorage.setLoginFailedAttempts(
        LocalStorage.maxLoginFailedAttempts + 1,
      );
      await LocalStorage.setLoginLockoutUntil(lockoutUntil);
      _startLockoutCountdown(lockoutUntil);
      _showLockoutMessage();
      return;
    }

    appSnackbar(
      heading: 'Connexion temporairement bloquée',
      message: serverMessage ??
          'Trop de tentatives. Veuillez réessayer un peu plus tard.',
      snackbarState: SnackbarState.warning,
    );
  }

  void _updateLockoutCountdown() {
    final lockoutUntil = LocalStorage.getLoginLockoutUntil();
    if (lockoutUntil == null) return;
    if (!lockoutUntil.isAfter(DateTime.now())) {
      LocalStorage.clearLoginAttempts();
      return;
    }
    _startLockoutCountdown(lockoutUntil);
  }

  void _startLockoutCountdown(DateTime lockoutUntil) {
    _lockoutTimer?.cancel();
    void updateRemainingTime() {
      final remaining = lockoutUntil.difference(DateTime.now());
      if (remaining <= Duration.zero) {
        _lockoutTimer?.cancel();
        lockoutRemainingSeconds.value = 0;
        LocalStorage.clearLoginAttempts();
        return;
      }
      lockoutRemainingSeconds.value = (remaining.inMilliseconds / 1000).ceil();
    }

    updateRemainingTime();
    _lockoutTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => updateRemainingTime(),
    );
  }

  void _showLockoutMessage() {
    final minutes = (lockoutRemainingSeconds.value + 59) ~/ 60;
    appSnackbar(
      heading: 'Connexion temporairement bloquée',
      message: 'Trop de tentatives. Réessayez dans $minutes minute(s).',
      snackbarState: SnackbarState.warning,
    );
  }

  void _applyFieldErrors(String rawMessage) {
    passwordError.value = "Mot de passe incorrect";
    formKey.currentState?.validate();
  }

  /// Clear form fields (for post-reset UX)
  void clear() {
    email.clear();
    password.clear();
    emailError.value = null;
    passwordError.value = null;
    update();
  }

  @override
  void onClose() {
    _lockoutTimer?.cancel();
    email.dispose();
    password.dispose();
    super.onClose();
  }
}
