import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/resources/data/resource_filter.dart';
import 'package:uni_tn/features/resources/data/resource_item.dart';

void main() {
  ResourceItem resource(String title, String uploadedBy) => ResourceItem(
    id: 'id',
    title: title,
    fileUrl: 'https://res.cloudinary.com/example/document.pdf',
    uploadedBy: uploadedBy,
  );

  test('filterResources matches title and uploader case-insensitively', () {
    final resources = [
      resource('CS106B Lecture Notes', 'alex@example.com'),
      resource('Linear Algebra Syllabus', 'sam@example.com'),
    ];

    expect(filterResources(resources, ''), hasLength(2));
    expect(
      filterResources(resources, 'LECTURE').single.title,
      'CS106B Lecture Notes',
    );
    expect(
      filterResources(resources, 'sam@').single.title,
      'Linear Algebra Syllabus',
    );
    expect(filterResources(resources, 'missing'), isEmpty);
  });
}
