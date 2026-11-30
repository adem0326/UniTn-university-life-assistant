import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/study_groups/data/study_group.dart';
import 'package:uni_tn/features/study_groups/data/study_group_service.dart';

StudyGroup _group({int? maxMembers}) {
  return StudyGroup(
    id: 'group-1',
    groupId: 'group-1',
    name: 'Algorithms Review',
    description: 'Weekly problem solving.',
    course: 'CS161',
    university: 'UniTN',
    fieldOfStudy: 'Computer Science',
    academicLevel: 'Bachelor',
    createdBy: 'uid-1',
    creatorName: 'Student One',
    membersCount: 4,
    maxMembers: maxMembers,
    category: 'Public',
  );
}

void main() {
  group('StudyGroup', () {
    test('reports full only when a valid limit is reached', () {
      expect(_group().isFull, isFalse);
      expect(_group(maxMembers: 5).isFull, isFalse);
      expect(_group(maxMembers: 4).isFull, isTrue);
    });
  });

  group('StudyGroupException', () {
    test('uses the message for both display and toString', () {
      const exception = StudyGroupException('This group is full.');

      expect(exception.message, 'This group is full.');
      expect(exception.toString(), 'This group is full.');
    });
  });
}
