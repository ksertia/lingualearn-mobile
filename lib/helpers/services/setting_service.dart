import 'package:dio/dio.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/models/user_model.dart';
import 'package:get/get.dart';

class AccountDeletionServiceException implements Exception {
  final String message;

  const AccountDeletionServiceException(this.message);
}

class SettingService {
  static Dio get _dio => Get.find<SessionController>().dio;

  /// Récupère le profil complet de l'utilisateur
  static Future<UserModel?> getUserProfile() async {
    try {
      final response = await _dio.get('/users/me');
      if (response.statusCode == 200 && response.data != null) {
        final dynamic data = response.data['data'];
        if (data is Map) {
          return UserModel.fromJson(Map<String, dynamic>.from(data));
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Déconnexion
  static Future<bool> userSignOut() async {
    try {
      final response = await _dio.post('/auth/logout');
      return response.statusCode == 200 && response.data['success'] == true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) return true;
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Supprime le compte courant en anonymisant ses données personnelles.
  static Future<void> deleteCurrentUser() async {
    await _dio.delete('/users/me');
  }

  /// Annule une demande de suppression pendant le délai de grâce.
  static Future<void> cancelAccountDeletion() async {
    final response = await _dio.post('/users/me/cancel-deletion');
    final data = response.data;
    if (data is! Map || data['success'] != true) {
      final message = data is Map ? data['message']?.toString() : null;
      throw AccountDeletionServiceException(
        message ?? 'Le serveur n’a pas confirmé l’annulation.',
      );
    }
  }
}
