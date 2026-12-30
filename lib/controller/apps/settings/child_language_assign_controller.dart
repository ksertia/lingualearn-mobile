import 'package:dio/dio.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/controller/my_controller.dart';
import 'package:tibi/helpers/services/languages_service.dart';
import 'package:tibi/helpers/utils/app_snackbar.dart';
import 'package:tibi/models/language_model.dart';
import 'package:tibi/models/level_model.dart';
import 'package:get/get.dart';

class ChildLanguageAssignController extends MyController {
  final RxBool isFetchingLanguages = false.obs;
  final RxBool isFetchingLevels = false.obs;
  final RxBool isAssigning = false.obs;
  final RxSet<String> removingLanguageIds = <String>{}.obs;

  final RxList<LanguageModel> languages = <LanguageModel>[].obs;
  final RxList<LevelModel> levels = <LevelModel>[].obs;
  final RxSet<String> enrolledLanguageIds = <String>{}.obs;

  final Rxn<LanguageModel> selectedLanguage = Rxn<LanguageModel>();
  final RxString selectedLevelId = ''.obs;
  final RxBool justAssigned = false.obs;

  Future<void> fetchEnrolledLanguages(String childId) async {
    try {
      final session = Get.find<SessionController>();
      final res = await LanguagesService.getChildProgress(childId,
          token: session.token.value);
      if (res != null) {
        enrolledLanguageIds.assignAll(
          res.data
              .map((item) => item.language?.id ?? '')
              .where((id) => id.isNotEmpty)
              .toSet(),
        );
      }
    } catch (_) {}
  }

  Future<void> fetchLanguages() async {
    try {
      isFetchingLanguages(true);
      final session = Get.find<SessionController>();

      final res =
          await LanguagesService.getLanguages(token: session.token.value);
      if (res != null) languages.assignAll(res);
    } catch (_) {
    } finally {
      isFetchingLanguages(false);
    }
  }

  Future<void> fetchLevels(String languageId) async {
    try {
      isFetchingLevels(true);
      levels.clear();
      selectedLevelId.value = '';

      final session = Get.find<SessionController>();

      final res = await LanguagesService.getLanguageLevels(
        languageId,
        token: session.token.value,
      );
      if (res != null) levels.assignAll(res);
    } catch (_) {
    } finally {
      isFetchingLevels(false);
    }
  }

  Future<bool> assign({
    required String childId,
    required String languageId,
    required String levelId,
  }) async {
    try {
      isAssigning(true);
      final session = Get.find<SessionController>();

      if (!enrolledLanguageIds.contains(languageId)) {
        final languageAssigned = await LanguagesService.assignLanguageToChild(
          childId: childId,
          languageId: languageId,
          token: session.token.value,
        );
        if (!languageAssigned) {
          appSnackbar(
            heading: 'Erreur',
            message: "Impossible d'assigner la langue à l'enfant.",
            snackbarState: SnackbarState.danger,
          );
          return false;
        }
        enrolledLanguageIds.add(languageId);
      }

      final levelAssigned = await LanguagesService.assignLanguageLevel(
        childId: childId,
        languageId: languageId,
        levelId: levelId,
        token: session.token.value,
      );

      if (!levelAssigned) {
        appSnackbar(
          heading: 'Erreur',
          message:
              'La langue est assignée, mais le niveau n’a pas pu être attribué.',
          snackbarState: SnackbarState.danger,
        );
        return false;
      }

      appSnackbar(
        heading: 'Succès',
        message: 'Langue et niveau assignés avec succès.',
        snackbarState: SnackbarState.success,
      );
      justAssigned.value = true;
      return true;
    } on DioException catch (error) {
      final statusCode = error.response?.statusCode;
      final serverMessage = error.response?.data is Map
          ? ((error.response!.data['message'] ?? error.response!.data['error'])
              ?.toString())
          : null;
      final message = switch (statusCode) {
        400 => serverMessage ??
            'La demande d’assignation est invalide. Vérifie que la langue est assignée avant le niveau.',
        401 =>
          'Ta session a expiré ou tu n’es pas autorisé à effectuer cette action.',
        403 => 'Tu n’es pas autorisé à modifier les langues de cet enfant.',
        404 => 'L’enfant, la langue ou le niveau est introuvable.',
        _ => "Impossible d'assigner la langue et le niveau pour le moment.",
      };
      appSnackbar(
        heading: 'Erreur',
        message: message,
        snackbarState: SnackbarState.danger,
      );
      return false;
    } catch (_) {
      appSnackbar(
        heading: 'Erreur',
        message: "Une erreur est survenue lors de l'attribution.",
      );
      return false;
    } finally {
      isAssigning(false);
    }
  }

  Future<bool> unassign({
    required String childId,
    required String languageId,
  }) async {
    if (removingLanguageIds.contains(languageId)) return false;
    removingLanguageIds.add(languageId);
    try {
      final session = Get.find<SessionController>();
      final success = await LanguagesService.unassignLanguageFromChild(
        childId: childId,
        languageId: languageId,
        token: session.token.value,
      );

      if (success) {
        enrolledLanguageIds.remove(languageId);
        appSnackbar(
          heading: 'Succès',
          message: 'La langue a été retirée du compte enfant.',
          snackbarState: SnackbarState.success,
        );
        return true;
      }

      appSnackbar(
        heading: 'Erreur',
        message: 'Impossible de retirer cette langue pour le moment.',
        snackbarState: SnackbarState.danger,
      );
      return false;
    } on DioException catch (error) {
      final message = switch (error.response?.statusCode) {
        401 => 'Ta session a expiré. Reconnecte-toi puis réessaie.',
        403 => 'Tu n’es pas autorisé à modifier les langues de cet enfant.',
        404 => 'L’enfant ou la langue est introuvable.',
        _ => 'Impossible de retirer cette langue pour le moment.',
      };
      appSnackbar(
        heading: 'Erreur',
        message: message,
        snackbarState: SnackbarState.danger,
      );
      return false;
    } catch (_) {
      appSnackbar(
        heading: 'Erreur',
        message: 'Une erreur est survenue lors du retrait de la langue.',
        snackbarState: SnackbarState.danger,
      );
      return false;
    } finally {
      removingLanguageIds.remove(languageId);
    }
  }
}
