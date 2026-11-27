import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/cloudinary_service.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key});

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isUploading = false;

  // Helper function to launch the Cloudinary file URL
  Future<void> _openFileUrl(String urlString) async {
    final Uri uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open file link: $urlString'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Method to pick any file (PDF, Word, image) and upload using bytes (Web & Mobile compatible)
  Future<void> _uploadResource(BuildContext context) async {
    // withData: true ensures bytes are loaded in memory on Flutter Web
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.single.bytes == null) return;

    Uint8List bytes = result.files.single.bytes!;
    String fileName = result.files.single.name;

    setState(() => _isUploading = true);

    // 1. Upload file bytes to Cloudinary auto upload
    String? fileUrl = await CloudinaryService.uploadBytes(bytes, fileName);

    if (fileUrl != null) {
      // 2. Save resource metadata in Cloud Firestore (CRUD: Create)
      await _firestore.collection('resources').add({
        'title': fileName,
        'fileUrl': fileUrl,
        'uploadedBy': FirebaseAuth.instance.currentUser?.email ?? 'Student',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document uploaded successfully!')),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload failed. Check your connection.'), backgroundColor: Colors.red),
        );
      }
    }

    setState(() => _isUploading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pedagogical Resources'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search course notes, slides, syllabi...',
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Expanded(
            // StreamBuilder fetches resources in real-time from Cloud Firestore (CRUD: Read)
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore.collection('resources').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('No resources uploaded yet. Upload your first note!'),
                  );
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(Icons.picture_as_pdf, color: AppColors.primary, size: 36),
                        title: Text(data['title'] ?? 'Untitled Resource'),
                        subtitle: Text('Uploaded by: ${data['uploadedBy'] ?? 'Unknown'}'),
                        trailing: IconButton(
                          tooltip: 'Download / View',
                          icon: const Icon(Icons.download_outlined),
                          onPressed: () {
                            String? fileUrl = data['fileUrl'];
                            if (fileUrl != null && fileUrl.isNotEmpty) {
                              _openFileUrl(fileUrl);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('File URL is invalid or missing.')),
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : () => _uploadResource(context),
        icon: _isUploading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : const Icon(Icons.upload_file),
        label: Text(_isUploading ? 'Uploading...' : 'Upload Resource'),
      ),
    );
  }
}
