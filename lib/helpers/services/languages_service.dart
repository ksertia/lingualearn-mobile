import 'package:dio/dio.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/models/language_model.dart';
import 'package:tibi/models/level_model.dart';
import 'package:tibi/models/child_progress_models.dart';
import 'package:get/get.dart';

class LanguagesService {
  static Dio get _dio => Get.find<SessionController>().dio;

  static Future<List<LanguageModel>?> getLanguages({
    String? token,
  }) async {
    try {
      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.get(
        '/languages',
        options: options,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        final data = response.data;
        if (data is Map) {
          final map = Map<String, dynamic>.from(data);
          final list = map['data'];
          if (list is List) {
            return list
                .whereType<Map>()
                .map(
                    (e) => LanguageModel.fromJson(Map<String, dynamic>.from(e)))
                .toList();
          }
        }
        if (data is List) {
          return data
              .whereType<Map>()
              .map((e) => LanguageModel.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      }

      return null;
    } on DioException catch (e) {
      _handleDioError(e, 'GetLanguages');
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<LevelModel>?> getLanguageLevels(
    String languageId, {
    String? token,
  }) async {
    try {
      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.get(
        '/languages/$languageId/levels',
        options: options,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        final data = response.data;
        if (data is Map) {
          final map = Map<String, dynamic>.from(data);
          final inner = map['data'];
          if (inner is Map) {
            final innerMap = Map<String, dynamic>.from(inner);
            final levels = innerMap['levels'];
            if (levels is List) {
              return levels
                  .whereType<Map>()
                  .map((e) => LevelModel.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
            }
          }
        }
      }

      return null;
    } on DioException catch (e) {
      _handleDioError(e, 'GetLanguageLevels');
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<ChildProgressResponseModel?> getChildProgress(
    String childId, {
    String? token,
  }) async {
    try {
      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.get(
        '/languages/children/$childId/progress',
        options: options,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        final data = response.data;
        if (data is Map<String, dynamic>) {
          return ChildProgressResponseModel.fromJson(data);
        }
        if (data is Map) {
          return ChildProgressResponseModel.fromJson(
            Map<String, dynamic>.from(data),
          );
        }
      }

      return null;
    } on DioException catch (e) {
      _handleDioError(e, 'GetChildProgress');
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> assignLanguageLevel({
    required String childId,
    required String languageId,
    required String levelId,
    String? token,
  }) async {
    try {
      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.post(
        '/languages/children/$childId/languages/$languageId/levels/$levelId/assign',
        options: options,
      );

      return (response.statusCode == 200 || response.statusCode == 201);
    } on DioException catch (e) {
      _handleDioError(e, 'AssignLanguageLevel');
      rethrow;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> assignLanguageToChild({
    required String childId,
    required String languageId,
    String? token,
  }) async {
    try {
      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.post(
        '/languages/children/$childId/languages/$languageId/assign',
        options: options,
      );

      return (response.statusCode == 200 || response.statusCode == 201);
    } on DioException catch (e) {
      _handleDioError(e, 'AssignLanguageToChild');
      rethrow;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> unassignLanguageFromChild({
    required String childId,
    required String languageId,
    String? token,
  }) async {
    try {
      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await _dio.delete(
        '/languages/children/$childId/languages/$languageId/unassign',
        options: options,
      );

      return response.statusCode == 200;
    } on DioException catch (e) {
      _handleDioError(e, 'UnassignLanguageFromChild');
      rethrow;
    } catch (_) {
      return false;
    }
  }

  static void _handleDioError(DioException e, String method) {
    Get.log('Network error ($method): ${e.message}');
  }
}
