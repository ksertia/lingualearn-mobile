import 'package:flutter_test/flutter_test.dart';
import 'package:tibi/models/child_progress_models.dart';

void main() {
  test('reads assigned languages from the current nested progress response',
      () {
    final progress = ChildProgressResponseModel.fromJson({
      'success': true,
      'data': {
        'stats': {'xp': 120},
        'languages': [
          {
            'id': 'language-id',
            'name': 'Mooré',
            'code': 'mos',
            'currentLevel': {
              'id': 'level-id',
              'name': 'Débutant',
            },
          },
        ],
      },
    });

    expect(progress.data, hasLength(1));
    expect(progress.data.single.language?.id, 'language-id');
    expect(progress.data.single.level?.id, 'level-id');
  });
}
