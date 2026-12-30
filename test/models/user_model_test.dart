import 'package:flutter_test/flutter_test.dart';
import 'package:tibi/models/user_model.dart';

void main() {
  test('reads names from a profile sibling of the user object', () {
    final user = UserModel.fromJson({
      'user': {
        'id': 'user-id',
        'email': 'learner@example.com',
        'phone': '+22670000000',
        'accountType': 'learner',
      },
      'profile': {
        'firstName': 'Olive',
        'lastName': 'Traore',
      },
      'deletionRequestedAt': '2026-12-28T11:00:00.000Z',
    });

    expect(user.firstName, 'Olive');
    expect(user.lastName, 'Traore');
    expect(user.email, 'learner@example.com');
    expect(user.phone, '+22670000000');
    expect(
      user.deletionRequestedAt,
      DateTime.parse('2026-12-28T11:00:00.000Z'),
    );

    final restoredUser = user.copyWith(clearDeletionRequestedAt: true);
    expect(restoredUser.deletionRequestedAt, isNull);
  });
}
