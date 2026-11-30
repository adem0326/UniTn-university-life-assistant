import 'package:cloud_firestore/cloud_firestore.dart';

class PlannerEvent {
  const PlannerEvent({
    required this.id,
    required this.title,
    required this.type,
    required this.location,
    required this.start,
    this.end,
    this.isCompleted = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String type;
  final String location;
  final DateTime start;
  final DateTime? end;
  final bool isCompleted;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  bool get isTask => const ['Assignment', 'Exam', 'Personal'].contains(type);

  factory PlannerEvent.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return PlannerEvent(
      id: data['eventId'] is String && (data['eventId'] as String).isNotEmpty
          ? data['eventId'] as String
          : doc.id,
      title: _text(data['title'], fallback: 'Untitled item'),
      type: _text(data['type'], fallback: 'Personal'),
      location: _text(data['location'], fallback: 'No location added'),
      start: _date(data['start']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      end: _date(data['end']),
      isCompleted: data['isCompleted'] == true,
      createdAt: data['createdAt'] is Timestamp
          ? data['createdAt'] as Timestamp
          : null,
      updatedAt: data['updatedAt'] is Timestamp
          ? data['updatedAt'] as Timestamp
          : null,
    );
  }

  Map<String, Object?> toMap({required String eventId}) {
    return <String, Object?>{
      'eventId': eventId,
      'title': title,
      'type': type,
      'location': location,
      'start': Timestamp.fromDate(start),
      'end': end == null ? null : Timestamp.fromDate(end!),
      'isCompleted': isCompleted,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static String _text(Object? value, {required String fallback}) {
    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
