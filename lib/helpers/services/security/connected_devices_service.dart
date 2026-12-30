import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:tibi/controller/apps/session_controller.dart';
import 'package:tibi/models/security/connected_device_model.dart';

class ConnectedDevicesException implements Exception {
  final String message;

  const ConnectedDevicesException(this.message);

  @override
  String toString() => message;
}

class ConnectedDevicesService {
  static Dio get _dio => Get.find<SessionController>().dio;

  static Future<List<ConnectedDeviceModel>> getConnectedDevices() async {
    final response = await _dio.get('/auth/sessions');
    final responseData = response.data;
    if (responseData is! Map) {
      throw const ConnectedDevicesException(
        'La réponse des sessions est invalide.',
      );
    }

    final body = Map<String, dynamic>.from(responseData);
    if (body['success'] != true) {
      throw ConnectedDevicesException(
        body['message']?.toString() ??
            'Impossible de charger les appareils connectés.',
      );
    }

    final rawData = body['data'];
    if (rawData is! Map || rawData['history'] is! List) {
      throw const ConnectedDevicesException(
        'La réponse des appareils reçue est invalide.',
      );
    }

    final data = Map<String, dynamic>.from(rawData);
    final sessions = <dynamic>[];
    final current = data['current'];
    if (current != null) {
      if (current is! Map) {
        throw const ConnectedDevicesException(
          'La session actuelle reçue est invalide.',
        );
      }
      sessions.add(current);
    }

    for (final item in data['history'] as List) {
      if (item is! Map) {
        throw const ConnectedDevicesException(
          'Une session reçue est invalide.',
        );
      }
      if (item['isExpired'] != true) {
        sessions.add(item);
      }
    }

    return sessions.map((item) {
      return ConnectedDeviceModel.fromJson(
        Map<String, dynamic>.from(item),
      );
    }).toList(growable: false);
  }

  static Future<void> revokeSession(String sessionId) async {
    final response = await _dio.delete(
      '/auth/sessions/${Uri.encodeComponent(sessionId)}',
    );
    final responseData = response.data;
    if (response.statusCode != 204 &&
        (responseData is! Map || responseData['success'] != true)) {
      final message =
          responseData is Map ? responseData['message']?.toString() : null;
      throw ConnectedDevicesException(
        message ?? 'Impossible de déconnecter cet appareil.',
      );
    }
  }
}
