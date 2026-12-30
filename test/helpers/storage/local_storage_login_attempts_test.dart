import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tibi/helpers/storage/local_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  test('persists login failures and lockout deadline', () async {
    final lockoutUntil = DateTime.now().add(const Duration(minutes: 10));

    await LocalStorage.setLoginFailedAttempts(6);
    await LocalStorage.setLoginLockoutUntil(lockoutUntil);

    expect(LocalStorage.getLoginFailedAttempts(), 6);
    expect(
      LocalStorage.getLoginLockoutUntil(),
      DateTime.fromMillisecondsSinceEpoch(lockoutUntil.millisecondsSinceEpoch),
    );
  });

  test('clears login failure and lockout state', () async {
    await LocalStorage.setLoginFailedAttempts(6);
    await LocalStorage.setLoginLockoutUntil(
      DateTime.now().add(const Duration(minutes: 10)),
    );

    await LocalStorage.clearLoginAttempts();

    expect(LocalStorage.getLoginFailedAttempts(), 0);
    expect(LocalStorage.getLoginLockoutUntil(), isNull);
  });
}
