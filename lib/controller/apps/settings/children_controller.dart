import 'package:dio/dio.dart';
import 'package:tibi/controller/my_controller.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/helpers/services/children_service.dart';
import 'package:tibi/helpers/utils/app_snackbar.dart';
import 'package:tibi/models/child_model.dart';
import 'package:tibi/models/child_profile_model.dart';
import 'package:get/get.dart';

class ChildrenController extends MyController {
  final RxBool isLoading = false.obs;
  final RxBool isFetching = false.obs;
  final RxBool hasChildrenLoadError = false.obs;
  final RxSet<String> resettingPasswordChildIds = <String>{}.obs;

  final RxList<ChildModel> children = <ChildModel>[].obs;
  final Map<String, ChildModel> _locallyCreatedChildren = {};
  int _childrenFetchRevision = 0;
  int _lastAppliedChildrenFetchRevision = 0;

  @override
  void onInit() {
    super.onInit();
    fetchMyChildren();
  }

  Future<void> fetchMyChildren() async {
    final fetchRevision = ++_childrenFetchRevision;
    try {
      isFetching(true);
      final res = await ChildrenService.getMyChildren();

      if (fetchRevision >= _lastAppliedChildrenFetchRevision) {
        final serverIds = res.map((child) => child.id).toSet();
        for (final child in res) {
          _locallyCreatedChildren.remove(child.id);
        }
        final pendingChildren = _locallyCreatedChildren.values
            .where((child) => !serverIds.contains(child.id));
        children.assignAll([...pendingChildren, ...res]);
        _lastAppliedChildrenFetchRevision = fetchRevision;
        hasChildrenLoadError(false);
      }
    } on DioException catch (error) {
      if (fetchRevision == _childrenFetchRevision) {
        hasChildrenLoadError(true);
        final message = switch (error.response?.statusCode) {
          401 => 'Ta session a expiré. Reconnecte-toi puis réessaie.',
          403 => 'Seul un compte parent peut consulter les comptes enfants.',
          _ => 'Impossible de charger la liste des apprenants. Réessaie.',
        };
        appSnackbar(
          heading: 'Chargement impossible',
          message: message,
          snackbarState: SnackbarState.warning,
        );
      }
    } on FormatException catch (error) {
      Get.log('Invalid children response: $error');
      if (fetchRevision == _childrenFetchRevision) {
        hasChildrenLoadError(true);
      }
    } catch (_) {
      if (fetchRevision == _childrenFetchRevision) {
        hasChildrenLoadError(true);
        appSnackbar(
          heading: 'Chargement impossible',
          message:
              'Une erreur est survenue pendant le chargement des apprenants.',
          snackbarState: SnackbarState.warning,
        );
      }
    } finally {
      if (fetchRevision == _childrenFetchRevision) {
        isFetching(false);
      }
    }
  }

  Future<bool> createSubAccount({
    required String firstName,
    required String lastName,
    required String password,
    String? email,
    String? phone,
  }) async {
    try {
      isLoading(true);

      final session = Get.find<SessionController>();
      final res = await ChildrenService.createChild(
        {
          'firstName': firstName,
          'lastName': lastName,
          'password': password,
          'email':
              (email != null && email.trim().isNotEmpty) ? email.trim() : null,
          'phone':
              (phone != null && phone.trim().isNotEmpty) ? phone.trim() : null,
        },
        token: session.token.value,
      );

      if (res != null) {
        final childId = res['childId']?.toString();
        if (childId != null && childId.isNotEmpty) {
          final child = ChildModel(
            id: childId,
            username: res['username']?.toString(),
            email: email,
            phone: phone,
            profile: ChildProfileModel(
              firstName: firstName,
              lastName: lastName,
            ),
          );
          _locallyCreatedChildren[childId] = child;
          children.removeWhere((existing) => existing.id == childId);
          children.insert(0, child);
        }

        appSnackbar(
          heading: 'Succès',
          message: 'Sous-compte créé avec succès',
        );
        await fetchMyChildren();
        return true;
      }

      appSnackbar(
        heading: 'Erreur',
        message: "Impossible de créer le sous-compte",
      );
      return false;
    } catch (_) {
      appSnackbar(
        heading: 'Erreur',
        message: "Une erreur est survenue",
      );
      return false;
    } finally {
      isLoading(false);
    }
  }

  Future<bool> resetChildPassword({
    required String childId,
    required String newPassword,
  }) async {
    if (resettingPasswordChildIds.contains(childId)) return false;
    resettingPasswordChildIds.add(childId);
    try {
      final success = await ChildrenService.resetChildPassword(
        childId: childId,
        newPassword: newPassword,
      );
      if (success) {
        appSnackbar(
          heading: 'Succès',
          message: 'Le mot de passe de l’apprenant a été réinitialisé.',
        );
        return true;
      }

      appSnackbar(
        heading: 'Erreur',
        message: 'La réinitialisation du mot de passe a échoué.',
        snackbarState: SnackbarState.danger,
      );
      return false;
    } on DioException catch (error) {
      final responseData = error.response?.data;
      final serverMessage = responseData is Map
          ? (responseData['message'] ?? responseData['error'])?.toString()
          : null;
      final message = switch (error.response?.statusCode) {
        400 => serverMessage ?? 'Le mot de passe est trop court.',
        401 => 'Ta session a expiré. Reconnecte-toi puis réessaie.',
        403 => 'Seul le parent peut réinitialiser ce mot de passe.',
        404 => 'Ce compte enfant est introuvable ou ne t’appartient pas.',
        _ => 'Impossible de réinitialiser le mot de passe pour le moment.',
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
        message: 'Une erreur est survenue pendant la réinitialisation.',
        snackbarState: SnackbarState.danger,
      );
      return false;
    } finally {
      resettingPasswordChildIds.remove(childId);
    }
  }
}
