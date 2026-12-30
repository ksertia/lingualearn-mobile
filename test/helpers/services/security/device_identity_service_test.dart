import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tibi/helpers/services/security/device_identity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reuses a persisted installation ID', () async {
    SharedPreferences.setMockInitialValues({});

    final first = await DeviceIdentityService.getCurrentDevice();
    final second = await DeviceIdentityService.getCurrentDevice();

    expect(first.deviceId, second.deviceId);
    expect(
      first.deviceId,
      matches(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(first.platform, isNotEmpty);
    expect(first.deviceName, isNotEmpty);
  });
}
