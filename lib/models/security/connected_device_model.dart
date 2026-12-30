class ConnectedDeviceModel {
  final String id;
  final String deviceId;
  final String deviceName;
  final String platform;
  final DateTime? createdAt;
  final DateTime? lastActiveAt;
  final bool isCurrent;

  const ConnectedDeviceModel({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.createdAt,
    required this.lastActiveAt,
    required this.isCurrent,
  });

  factory ConnectedDeviceModel.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? json['sessionId']?.toString() ?? '';
    if (id.isEmpty) {
      throw const FormatException('Session response is missing its id.');
    }

    final rawDevice = json['device'];
    final device = rawDevice is Map
        ? Map<String, dynamic>.from(rawDevice)
        : <String, dynamic>{};
    final userAgent = device['userAgent']?.toString() ?? '';
    final platform = device['platform']?.toString() ??
        json['platform']?.toString() ??
        _platformFromUserAgent(userAgent);

    return ConnectedDeviceModel(
      id: id,
      deviceId:
          device['deviceId']?.toString() ?? json['deviceId']?.toString() ?? '',
      deviceName: device['deviceName']?.toString() ??
          json['deviceName']?.toString() ??
          _deviceNameFromUserAgent(userAgent, platform),
      platform: platform,
      createdAt: _parseDate(json['createdAt']),
      lastActiveAt: _parseDate(
        json['lastActivity'] ?? json['lastActiveAt'] ?? json['lastActivityAt'],
      ),
      isCurrent: json['isCurrent'] == true,
    );
  }

  static String _platformFromUserAgent(String userAgent) {
    final value = userAgent.toLowerCase();
    if (value.contains('android')) return 'android';
    if (value.contains('iphone') ||
        value.contains('ipad') ||
        value.contains('ipod') ||
        value.contains('cpu os')) {
      return 'ios';
    }
    if (value.contains('windows')) return 'windows';
    if (value.contains('mac os')) return 'macos';
    if (value.contains('linux')) return 'linux';
    if (value.contains('mozilla') || value.contains('chrome')) return 'web';
    return '';
  }

  static String _deviceNameFromUserAgent(String userAgent, String platform) {
    final value = userAgent.toLowerCase();
    if (value.contains('dart/')) return 'Application mobile';

    final browser = value.contains('edg/')
        ? 'Edge'
        : value.contains('firefox/')
            ? 'Firefox'
            : value.contains('chrome/')
                ? 'Chrome'
                : value.contains('safari/')
                    ? 'Safari'
                    : '';
    final device = switch (platform) {
      'android' => 'Android',
      'ios' => 'iPhone/iPad',
      'windows' => 'Windows',
      'macos' => 'Mac',
      'linux' => 'Linux',
      'web' => 'Navigateur web',
      _ => 'Appareil',
    };

    if (browser.isEmpty) return device;
    if (platform == 'web') return browser;
    return '$browser sur $device';
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
