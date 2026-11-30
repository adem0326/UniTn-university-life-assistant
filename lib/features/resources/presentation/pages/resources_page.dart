import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/bookmark_button.dart';
import '../../../bookmarks/data/bookmark_item.dart';
import '../../data/resource_filter.dart';
import '../../data/resource_item.dart';
import '../../data/resource_service.dart';

class ResourcesPage extends StatefulWidget {
  const ResourcesPage({super.key, this.service});

  final ResourceService? service;

  @override
  State<ResourcesPage> createState() => _ResourcesPageState();
}

class _ResourcesPageState extends State<ResourcesPage> {
  late final ResourceService _service = widget.service ?? ResourceService();
  final TextEditingController _searchController = TextEditingController();
  bool _isUploading = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Helper function to launch the Cloudinary file URL
  Future<void> _openFileUrl(String urlString) async {
    final Uri uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open file link: $urlString'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Method to pick any file (PDF, Word, image) and upload using bytes (Web & Mobile compatible)
  Future<void> _uploadResource(BuildContext context) async {
    final messenger = ScaffoldMessenger.maybeOf(context);

    // withData: true ensures bytes are loaded in memory on Flutter Web
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: true,
    );

    if (result == null || result.files.single.bytes == null) return;

    Uint8List bytes = result.files.single.bytes!;
    String fileName = result.files.single.name;

    setState(() => _isUploading = true);

    try {
      await _service.uploadResource(
        bytes: bytes,
        fileName: fileName,
        uploadedBy: FirebaseAuth.instance.currentUser?.email ?? 'Student',
      );
      if (mounted) {
        messenger?.showSnackBar(
          const SnackBar(content: Text('Document uploaded successfully!')),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        messenger?.showSnackBar(
          SnackBar(
            content: Text('Upload failed. $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pedagogical Resources')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              key: const Key('resources_search_field'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search course notes, slides, syllabi...',
                prefixIcon: const Icon(Icons.search, color: AppColors.primary),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: _searchController.clear,
                        icon: const Icon(Icons.close),
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            // StreamBuilder fetches resources in real-time from Cloud Firestore (CRUD: Read)
            child: StreamBuilder<List<ResourceItem>>(
              stream: _service.watchResources(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load resources: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final resources = snapshot.data ?? const <ResourceItem>[];

                if (resources.isEmpty) {
                  return const Center(
                    child: Text(
                      'No resources uploaded yet. Upload your first note!',
                    ),
                  );
                }

                final visibleResources = filterResources(
                  resources,
                  _searchQuery,
                );
                if (visibleResources.isEmpty) {
                  return const Center(
                    child: Text('No resources match your search'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: visibleResources.length,
                  itemBuilder: (context, index) {
                    final resource = visibleResources[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(
                          Icons.picture_as_pdf,
                          color: AppColors.primary,
                          size: 36,
                        ),
                        title: Text(resource.title),
                        subtitle: Text('Uploaded by: ${resource.uploadedBy}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Download / View',
                              icon: const Icon(Icons.download_outlined),
                              onPressed: () {
                                if (resource.fileUrl.isNotEmpty) {
                                  _openFileUrl(resource.fileUrl);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'File URL is invalid or missing.',
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                            BookmarkButton(
                              type: BookmarkType.resource,
                              itemId: resource.id,
                            ),
                          ],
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
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(Icons.upload_file),
        label: Text(_isUploading ? 'Uploading...' : 'Upload Resource'),
      ),
    );
  }
}
