import 'package:dio/dio.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/helpers/constant/app_constant.dart';
import 'package:tibi/models/child_model.dart';
import 'package:tibi/models/children_response_model.dart';
import 'package:get/get.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

class ChildrenService {
  static final Dio dio = Dio(
    BaseOptions(
      baseUrl: AppConstant.baseURl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  )..interceptors.add(
      PrettyDioLogger(
        requestHeader: true,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
        compact: true,
        maxWidth: 90,
      ),
    );

  static Future<List<ChildModel>> getMyChildren() async {
    final response =
        await Get.find<SessionController>().dio.get('/users/my-children');

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        response.data is Map) {
      final result = ChildrenResponseModel.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );
      if (result.success) return result.data;
    }

    throw const FormatException(
      'La réponse de la liste des comptes enfants est invalide.',
    );
  }

  static Future<Map<String, dynamic>?> createChild(
    Map<String, dynamic> data, {
    String? token,
  }) async {
    try {
      final payload = Map<String, dynamic>.from(data);
      payload.removeWhere((key, value) => value == null);

      final options = Options(
        headers: {
          if (token != null && token.isNotEmpty)
            'Authorization': 'Bearer $token',
        },
      );

      final response = await dio.post(
        '/auth/children',
        data: payload,
        options: options,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data != null) {
        if (response.data is Map<String, dynamic>) {
          return response.data as Map<String, dynamic>;
        }
        return <String, dynamic>{'data': response.data};
      }

      return null;
    } on DioException catch (e) {
      _handleDioError(e, 'CreateChild');
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> resetChildPassword({
    required String childId,
    required String newPassword,
  }) async {
    final response = await Get.find<SessionController>().dio.patch(
      '/auth/children/$childId/reset-password',
      data: {'newPassword': newPassword},
    );

    return response.statusCode == 200;
  }

  static void _handleDioError(DioException e, String method) {
    Get.log('Network error ($method): ${e.message}');
  }
}
