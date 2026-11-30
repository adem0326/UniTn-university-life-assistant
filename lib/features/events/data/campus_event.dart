import 'package:cloud_firestore/cloud_firestore.dart';

class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    this.imagePublicId,
    this.eventDate,
    this.startTime = '',
    required this.location,
    required this.university,
    required this.category,
    required this.creatorId,
    required this.creatorName,
    this.creatorPhotoUrl,
    this.createdAt,
    this.updatedAt,
    this.status = 'active',
    this.participantsCount = 0,
  });

  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String? imagePublicId;
  final Timestamp? eventDate;
  final String startTime;
  final String location;
  final String university;
  final String category;
  final String creatorId;
  final String creatorName;
  final String? creatorPhotoUrl;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;
  final String status;
  final int participantsCount;

  DateTime? get dateTime => eventDate?.toDate();

  bool get isUpcoming {
    final date = dateTime;
    if (date == null) return true;
    return !date.isBefore(DateTime.now().subtract(const Duration(hours: 6)));
  }

  bool isOwnedBy(String? uid) =>
      uid != null && uid.isNotEmpty && creatorId == uid;

  factory CampusEvent.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    return CampusEvent(
      id: _text(data['eventId']) ?? doc.id,
      title: _text(data['title']) ?? 'Untitled event',
      description: _text(data['description']) ?? '',
      imageUrl: _text(data['imageUrl']),
      imagePublicId: _text(data['imagePublicId']),
      eventDate: data['date'] is Timestamp ? data['date'] as Timestamp : null,
      startTime: _text(data['startTime']) ?? '',
      location: _text(data['location']) ?? 'Campus',
      university: _text(data['university']) ?? '',
      category: _text(data['category']) ?? 'General',
      creatorId: _text(data['creatorId']) ?? '',
      creatorName: _text(data['creatorName']) ?? 'Student',
      creatorPhotoUrl: _text(data['creatorPhotoUrl']),
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
      status: _text(data['status']) ?? 'active',
      participantsCount: _readCount(data['participantsCount']),
    );
  }

  static String? _text(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }

  static int _readCount(Object? value) {
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
