import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceIdentityException implements Exception {
  final String message;

  const DeviceIdentityException(this.message);

  @override
  String toString() => message;
}

class DeviceIdentity {
  final String deviceId;
  final String deviceName;
  final String platform;

  const DeviceIdentity({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
  });

  Map<String, String> toJson() => {
        'deviceId': deviceId,
        'deviceName': deviceName,
        'platform': platform,
      };
}

class DeviceIdentityService {
  static const _installationIdKey = 'tibi_device_installation_id';

  static Future<DeviceIdentity> getCurrentDevice() async {
    final preferences = await SharedPreferences.getInstance();
    var deviceId = preferences.getString(_installationIdKey);
    if (deviceId == null || deviceId.isEmpty) {
      deviceId = _generateInstallationId();
      final saved = await preferences.setString(_installationIdKey, deviceId);
      if (!saved) {
        throw const DeviceIdentityException(
          'Impossible de sauvegarder l’identifiant de cet appareil.',
        );
      }
    }

    final platform = _getPlatform();
    return DeviceIdentity(
      deviceId: deviceId,
      deviceName: _getDeviceName(platform),
      platform: platform,
    );
  }

  static String _generateInstallationId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }

  static String _getPlatform() {
    if (kIsWeb) return 'web';
    return defaultTargetPlatform.name.toLowerCase();
  }

  static String _getDeviceName(String platform) {
    switch (platform) {
      case 'android':
        return 'Téléphone Android';
      case 'ios':
        return 'Appareil iOS';
      case 'macos':
        return 'Ordinateur Mac';
      case 'windows':
        return 'Ordinateur Windows';
      case 'linux':
        return 'Ordinateur Linux';
      case 'fuchsia':
        return 'Appareil Fuchsia';
      case 'web':
        return 'Navigateur web';
      default:
        return 'Appareil';
    }
  }
}
