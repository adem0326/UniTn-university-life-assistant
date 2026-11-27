import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/services/cloudinary_service.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, this.creatingProfile = false});

  final bool creatingProfile;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  // Text controllers for profile form fields
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _universityController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  String? _field;
  String? _level;
  Uint8List? _imageBytes; // Image bytes for cross-platform preview & upload
  String? _uploadedPhotoUrl;
  bool _isUploadingPhoto = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadExistingUserData();
  }

  // Load current user data from Firestore on page open
  Future<void> _loadExistingUserData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        DocumentSnapshot doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          setState(() {
            _nameController.text = data['fullName'] ?? '';
            _universityController.text = data['university'] ?? '';
            _bioController.text = data['bio'] ?? '';
            _field = data['fieldOfStudy'];
            _level = data['academicLevel'];
            _uploadedPhotoUrl = data['photoUrl'];
          });
        }
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    }
  }

  // Pick image and upload to Cloudinary using bytes (Web & Mobile compatible)
  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() => _isUploadingPhoto = true);

      Uint8List bytes = await pickedFile.readAsBytes();
      String fileName = pickedFile.name;

      // Upload to Cloudinary free tier using bytes
      String? downloadUrl = await CloudinaryService.uploadBytes(bytes, fileName);

      setState(() {
        _imageBytes = bytes;
        _uploadedPhotoUrl = downloadUrl;
        _isUploadingPhoto = false;
      });

      if (downloadUrl != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile photo uploaded successfully!')),
        );
      }
    }
  }

  // Save profile updates to Cloud Firestore (CRUD: Update)
  Future<void> _saveProfileToFirestore() async {
    setState(() => _isSaving = true);
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
          'fullName': _nameController.text.trim(),
          'university': _universityController.text.trim(),
          'fieldOfStudy': _field ?? 'Computer Science',
          'academicLevel': _level ?? 'Junior',
          'bio': _bioController.text.trim(),
          if (_uploadedPhotoUrl != null) 'photoUrl': _uploadedPhotoUrl,
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving profile: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Explicitly force a back arrow that returns to the app interface
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.of(context).pushReplacementNamed('/app');
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(widget.creatingProfile ? 'Create profile' : 'Edit profile'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: AppColors.primaryContainer,
                    // Use MemoryImage for cross-platform preview
                    backgroundImage: _imageBytes != null
                        ? MemoryImage(_imageBytes!) as ImageProvider
                        : (_uploadedPhotoUrl != null
                            ? NetworkImage(_uploadedPhotoUrl!) as ImageProvider
                            : null),
                    child: (_imageBytes == null && _uploadedPhotoUrl == null)
                        ? const Icon(
                            Icons.person,
                            size: 56,
                            color: AppColors.primary,
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        tooltip: 'Change profile photo',
                        onPressed: _isUploadingPhoto ? null : _pickAndUploadImage,
                        icon: const Icon(
                          Icons.photo_camera_outlined,
                          color: AppColors.surface,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // 1. Full name
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Full name', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_outline, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. University (Text field / champ de saisie)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('University', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _universityController,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.account_balance_outlined, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 3. Field of study
            _ProfileDropdown(
              label: 'Field of study',
              value: _field ?? 'Computer Science',
              items: const [
                'Computer Science',
                'Electrical Engineering',
                'Data Science',
                'Business',
              ],
              onChanged: (value) => setState(() => _field = value),
            ),
            const SizedBox(height: 16),

            // 4. Academic level
            _ProfileDropdown(
              label: 'Academic level',
              value: _level ?? 'Junior',
              items: const [
                'Freshman',
                'Sophomore',
                'Junior',
                'Senior',
                'Graduate',
              ],
              onChanged: (value) => setState(() => _level = value),
            ),
            const SizedBox(height: 16),

            // 5. Bio
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bio', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bioController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.notes_outlined, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 6. Save button
            ElevatedButton(
              onPressed: _isSaving ? null : _saveProfileToFirestore,
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      widget.creatingProfile ? 'Create profile' : 'Save changes',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDropdown extends StatelessWidget {
  const _ProfileDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: value,
          isDense: true,
          isExpanded: true,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 12),
          ),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
