import 'package:flutter_test/flutter_test.dart';
import 'package:musamimuk/core/utils/contest_utils.dart';
import 'package:musamimuk/data/models/contest_item.dart';

ContestItem _contest({
  String? status,
  bool? isActive,
  bool? isCompleted,
  String? endDate,
  int? submissionsCount,
  int? acceptedCount,
  int? rejectedCount,
}) {
  return ContestItem(
    id: 1,
    name: 'Test',
    fileUrl: 'https://example.test/c.png',
    status: status,
    isActive: isActive,
    isCompleted: isCompleted,
    endDate: endDate,
    submissionsCount: submissionsCount,
    acceptedCount: acceptedCount,
    rejectedCount: rejectedCount,
  );
}

void main() {
  group('isContestClosed', () {
    test('active / upcoming stay open', () {
      expect(isContestClosed(_contest(status: 'active')), isFalse);
      expect(isContestClosed(_contest(status: 'upcoming')), isFalse);
    });

    test('ended / completed are closed', () {
      expect(isContestClosed(_contest(status: 'ended')), isTrue);
      expect(isContestClosed(_contest(status: 'completed')), isTrue);
      expect(isContestClosed(_contest(isCompleted: true)), isTrue);
    });
  });

  group('splitContestsOpenClosed', () {
    test('buckets correctly', () {
      final split = splitContestsOpenClosed([
        _contest(status: 'active'),
        _contest(status: 'ended'),
        _contest(status: 'upcoming'),
      ]);
      expect(split.open, hasLength(2));
      expect(split.closed, hasLength(1));
    });
  });

  group('isContestResultsAnnounced', () {
    test('completed contests show results', () {
      expect(
        isContestResultsAnnounced(
          _contest(status: 'completed'),
          hasWinners: false,
        ),
        isTrue,
      );
    });

    test('null contest falls back to winners flag', () {
      expect(isContestResultsAnnounced(null, hasWinners: true), isTrue);
      expect(isContestResultsAnnounced(null, hasWinners: false), isFalse);
    });
  });

  group('ContestSubmissionStats', () {
    test('fromContestItem maps counts', () {
      final stats = ContestSubmissionStats.fromContestItem(
        _contest(submissionsCount: 10, acceptedCount: 4, rejectedCount: 1),
      );
      expect(stats.submitted, 10);
      expect(stats.accepted, 4);
      expect(stats.rejected, 1);
      expect(stats.hasAny, isTrue);
    });
  });

  group('parseOptionalCount', () {
    test('reads first present key', () {
      expect(
        parseOptionalCount({'a': null, 'b': '7', 'c': 9}, ['a', 'b', 'c']),
        7,
      );
    });
  });
}
