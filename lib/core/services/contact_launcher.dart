import 'package:url_launcher/url_launcher.dart';

class ContactLaunchException implements Exception {
  const ContactLaunchException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ContactLauncher {
  static Future<void> open(String rawContact) async {
    final contact = rawContact.trim();
    if (contact.isEmpty) {
      throw const ContactLaunchException('No contact information provided.');
    }

    Uri uri;
    if (contact.contains('@')) {
      uri = Uri(scheme: 'mailto', path: contact);
    } else if (contact.startsWith('http://') ||
        contact.startsWith('https://')) {
      uri = Uri.tryParse(contact) ??
          (throw const ContactLaunchException('Invalid contact link.'));
    } else if (RegExp(r'^[+\d][\d\s()\-]{5,}$').hasMatch(contact)) {
      uri = Uri(scheme: 'sms', path: contact);
    } else {
      throw const ContactLaunchException(
        'Contact information must be an email, phone number, or link.',
      );
    }

    final canLaunch = await canLaunchUrl(uri);
    if (!canLaunch) {
      throw const ContactLaunchException(
        'This device cannot open the provided contact method.',
      );
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static Future<void> openMap(String location) async {
    final query = location.trim();
    if (query.isEmpty) {
      throw const ContactLaunchException('No location provided.');
    }
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    if (!await canLaunchUrl(uri)) {
      throw const ContactLaunchException('This device cannot open maps.');
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
