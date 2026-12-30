import 'package:flutter_test/flutter_test.dart';
import 'package:tibi/models/security/connected_device_model.dart';

void main() {
  test('parses the connected-device API response shape', () {
    final device = ConnectedDeviceModel.fromJson({
      'id': 'session-123',
      'device': {
        'deviceId': 'install-123',
        'deviceName': 'Téléphone Android',
        'platform': 'android',
        'userAgent': 'Dart/3.14 (dart:io)',
      },
      'createdAt': '2026-12-24T08:00:00.000Z',
      'lastActivity': '2026-12-24T09:00:00.000Z',
      'isCurrent': true,
    });

    expect(device.id, 'session-123');
    expect(device.deviceId, 'install-123');
    expect(device.deviceName, 'Téléphone Android');
    expect(device.platform, 'android');
    expect(device.createdAt, DateTime.parse('2026-12-24T08:00:00.000Z'));
    expect(device.lastActiveAt, DateTime.parse('2026-12-24T09:00:00.000Z'));
    expect(device.isCurrent, isTrue);
  });

  test('derives a readable name for history entries with only user agent', () {
    final device = ConnectedDeviceModel.fromJson({
      'id': 'session-456',
      'device': {
        'userAgent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Firefox/162.0',
      },
      'isCurrent': false,
    });

    expect(device.deviceName, 'Firefox sur Windows');
    expect(device.platform, 'windows');
  });
}
