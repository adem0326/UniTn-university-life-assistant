import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class CampusUserProfile {
  const CampusUserProfile({
    required this.uid,
    required this.fullName,
    this.email,
    this.university = '',
    this.fieldOfStudy = '',
    this.academicLevel = '',
    this.photoUrl,
  });

  final String uid;
  final String fullName;
  final String? email;
  final String university;
  final String fieldOfStudy;
  final String academicLevel;
  final String? photoUrl;

  factory CampusUserProfile.fromDocument(
    DocumentSnapshot<Map<String, dynamic>>? doc, {
    required String uid,
    String? fallbackEmail,
  }) {
    final data = doc?.data() ?? <String, dynamic>{};

    return CampusUserProfile(
      uid: uid,
      fullName: cleanText(data['fullName']) ??
          cleanText(fallbackEmail) ??
          'Student',
      email: cleanText(data['email']) ?? fallbackEmail,
      university: cleanText(data['university']) ?? '',
      fieldOfStudy: cleanText(data['fieldOfStudy']) ?? '',
      academicLevel: cleanText(data['academicLevel']) ?? '',
      photoUrl: cleanText(data['photoUrl']),
    );
  }

  static String? cleanText(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}

class CampusProfileService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  String? get currentUserId {
    try {
      return _auth.currentUser?.uid;
    } on Object {
      return null;
    }
  }

  Stream<User?> get authStateChanges {
    try {
      return _auth.authStateChanges();
    } on Object {
      return Stream<User?>.value(null);
    }
  }

  Future<CampusUserProfile> getProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    String? fallbackEmail;
    try {
      fallbackEmail = _auth.currentUser?.email;
    } on Object {
      fallbackEmail = null;
    }
    return CampusUserProfile.fromDocument(
      doc,
      uid: uid,
      fallbackEmail: fallbackEmail,
    );
  }

  /// Cloudinary's unsigned upload response only exposes `secure_url`.
  /// Deriving the public id from that URL keeps `imagePublicIds` useful
  /// without changing the shared upload service.
  static String? publicIdFromCloudinaryUrl(String? url) {
    if (!isUsableImageUrl(url)) return null;
    final segments = Uri.parse(url!).pathSegments;
    final uploadIndex = segments.indexOf('upload');
    if (uploadIndex < 0 || uploadIndex + 1 >= segments.length) return null;

    final remaining = segments.skip(uploadIndex + 1).toList();
    if (remaining.isNotEmpty && RegExp(r'^v\d+$').hasMatch(remaining.first)) {
      remaining.removeAt(0);
    }
    if (remaining.isEmpty) return null;

    final last = remaining.last;
    final dot = last.lastIndexOf('.');
    final fileName = dot > 0 ? last.substring(0, dot) : last;
    remaining[remaining.length - 1] = fileName;
    return remaining.join('/');
  }

  static bool isUsableImageUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    return uri != null &&
        uri.isAbsolute &&
        uri.scheme == 'https' &&
        uri.host == 'res.cloudinary.com';
  }
}
