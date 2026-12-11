import 'package:adcc/features/challenges/models/challenge_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ChallengeModel build(String status, {DateTime? end}) => ChallengeModel.fromJson({
        '_id': 'c1',
        'title': 'T',
        'description': 'D',
        'status': status,
        if (end != null) 'endDate': end.toIso8601String(),
      });

  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final lastWeek = DateTime.now().subtract(const Duration(days: 7));

  test('active / upcoming challenges that have not ended are joinable', () {
    expect(build('Active', end: tomorrow).isOpenForJoining, isTrue);
    expect(build('Upcoming', end: tomorrow).isOpenForJoining, isTrue);
    expect(build('Active').isOpenForJoining, isTrue);
  });

  test('closed, completed, draft or ended challenges are not joinable', () {
    for (final s in ['Closed', 'Completed', 'Draft', 'Disabled', 'Archived']) {
      expect(build(s, end: tomorrow).isOpenForJoining, isFalse, reason: s);
    }
    expect(build('Active', end: lastWeek).isOpenForJoining, isFalse);
  });
}
