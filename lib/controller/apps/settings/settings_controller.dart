import 'dart:developer';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/helpers/localizations/language.dart';
import 'package:tibi/helpers/services/setting_service.dart';
import 'package:tibi/helpers/storage/local_storage.dart';
import 'package:tibi/helpers/utils/app_snackbar.dart';
import 'package:tibi/models/user_model.dart';
import 'package:tibi/widgets/bottom_bar/navigation_provider.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

class SettingsController extends GetxController {
  final isDarkMode = false.obs;
  RxBool isLoading = false.obs;
  final isDeletingAccount = false.obs;
  final isCancelingDeletion = false.obs;

  Rx<UserModel?> user = Rx<UserModel?>(null);

  RxList<String> languageList =
      <String>["french", "english", "moore", "dioula"].obs;
  final RxInt selectedLanguageIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _loadSelectedLanguageIndex();
    fetchUserProfile();
  }

  Future<void> fetchUserProfile() async {
    try {
      isLoading(true);
      final userData = await SettingService.getUserProfile();
      if (userData != null) {
        user.value = userData;
      }
    } catch (e) {
      log("Erreur lors de la récupération du profil: $e");
    } finally {
      isLoading(false);
    }
  }

  Future<void> _loadSelectedLanguageIndex() async {
    final int? savedIndex = await LocalStorage.getLanguageIndex();
    if (savedIndex != null &&
        savedIndex >= 0 &&
        savedIndex < languageList.length) {
      selectedLanguageIndex.value = savedIndex;
    } else {
      selectedLanguageIndex.value = 0;
      await LocalStorage.setLanguageIndex(0);
    }
  }

  Future<void> selectLanguage(int index) async {
    selectedLanguageIndex.value = index;
    await LocalStorage.setLanguageIndex(index);

    if (index < Language.languages.length) {
      Get.updateLocale(Language.languages[index] as Locale);
    } else {
      Get.updateLocale(Language.languages.first as Locale);
    }
  }

  // ---------------- LOGOUT ----------------
  Future<void> onLogout() async {
    try {
      isLoading(true);

      final isLogout = await SettingService.userSignOut();

      if (isLogout) {
        await LocalStorage.removeLoggedInUser();

        final session = Get.find<SessionController>();
        session.clearSession();

        Provider.of<NavigationProvider>(
          Get.context!,
          listen: false,
        ).resetIndex();

        appSnackbar(
          heading: "Déconnexion",
          message: "À bientôt !",
        );

        Get.offAllNamed('/login');
      } else {
        appSnackbar(
          heading: "Erreur",
          message: "Le serveur n'a pas pu valider la déconnexion.",
        );
      }
    } catch (e, st) {
      print("[Logout] Erreur fatale: $e\n$st");
      appSnackbar(
        heading: "Erreur",
        message: "Une erreur est survenue lors de la déconnexion.",
      );
    } finally {
      isLoading(false);
    }
  }

  Future<void> onDeleteAccount() async {
    if (isDeletingAccount.value) return;
    isDeletingAccount(true);
    try {
      await SettingService.deleteCurrentUser();
      final currentUser = user.value;
      if (currentUser != null) {
        user.value = currentUser.copyWith(
          deletionRequestedAt: DateTime.now().toUtc(),
        );
      }
      appSnackbar(
        heading: 'Demande enregistrée',
        message: 'Ton compte reste actif. Tu peux continuer à l’utiliser et '
            'annuler sa suppression pendant 30 jours.',
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 400) {
        await fetchUserProfile();
        appSnackbar(
          heading: 'Demande non traitée',
          message: 'Une suppression est peut-être déjà demandée, ou le compte '
              'a déjà été supprimé définitivement.',
          snackbarState: SnackbarState.warning,
        );
      } else if (error.response?.statusCode == 401) {
        appSnackbar(
          heading: 'Session expirée',
          message: 'Reconnecte-toi puis réessaie.',
          snackbarState: SnackbarState.warning,
        );
      } else {
        appSnackbar(
          heading: 'Suppression impossible',
          message: error.response == null
              ? 'Vérifie ta connexion internet puis réessaie.'
              : 'Le serveur n’a pas pu supprimer le compte. Réessaie plus tard.',
          snackbarState: SnackbarState.warning,
        );
      }
    } finally {
      isDeletingAccount(false);
    }
  }

  Future<void> onCancelAccountDeletion() async {
    if (isCancelingDeletion.value) return;
    isCancelingDeletion(true);
    try {
      await SettingService.cancelAccountDeletion();
      final currentUser = user.value;
      if (currentUser != null) {
        user.value = currentUser.copyWith(clearDeletionRequestedAt: true);
      }
      appSnackbar(
        heading: 'Demande annulée',
        message: 'La suppression de ton compte a été annulée.',
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 400) {
        appSnackbar(
          heading: 'Annulation impossible',
          message:
              'Aucune demande en attente, ou le délai de grâce est expiré.',
          snackbarState: SnackbarState.warning,
        );
      } else if (error.response?.statusCode == 401) {
        appSnackbar(
          heading: 'Session expirée',
          message: 'Reconnecte-toi puis réessaie.',
          snackbarState: SnackbarState.warning,
        );
      } else {
        appSnackbar(
          heading: 'Annulation impossible',
          message: error.response == null
              ? 'Vérifie ta connexion internet puis réessaie.'
              : 'Le serveur n’a pas pu annuler la demande. Réessaie plus tard.',
          snackbarState: SnackbarState.warning,
        );
      }
    } on AccountDeletionServiceException catch (error) {
      appSnackbar(
        heading: 'Annulation impossible',
        message: error.message,
        snackbarState: SnackbarState.warning,
      );
    } finally {
      isCancelingDeletion(false);
    }
  }
}
