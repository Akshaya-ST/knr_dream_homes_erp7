import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _fullName;
  late TextEditingController _email;
  late TextEditingController _contact;
  late TextEditingController _dob;
  late TextEditingController _homeAddress;
  late TextEditingController _emergencyContact;
  late TextEditingController _emergencyAddress;
  late TextEditingController _socialLinks;
  late TextEditingController _designation;
  Uint8List? _imageBytes;

  @override
  void initState() {
    super.initState();
    final u = appState.currentUser;
    _fullName = TextEditingController(text: u?.fullName ?? '');
    _email = TextEditingController(text: u?.email ?? '');
    _contact = TextEditingController(text: u?.mobile ?? '');
    _dob = TextEditingController(
        text: u?.dateOfBirth != null ? dmy(u!.dateOfBirth!) : '');
    _homeAddress = TextEditingController(text: u?.homeAddress ?? '');
    _emergencyContact =
        TextEditingController(text: u?.emergencyContactNumber ?? '');
    _emergencyAddress =
        TextEditingController(text: u?.emergencyContactAddress ?? '');
    _socialLinks = TextEditingController(text: u?.socialMediaLinks ?? '');
    _designation = TextEditingController(text: u?.designation ?? '—');
    _imageBytes = u?.profileImageBytes;
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _contact.dispose();
    _dob.dispose();
    _homeAddress.dispose();
    _emergencyContact.dispose();
    _emergencyAddress.dispose();
    _socialLinks.dispose();
    _designation.dispose();
    super.dispose();
  }

  DateTime? _parseDob(String text) {
    final p = text.trim().split('-');
    if (p.length != 3) return null;
    final d = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final y = int.tryParse(p[2]);
    if (d == null || m == null || y == null) return null;
    return DateTime(y, m, d);
  }

  void _save() {
    appState.updateProfile(
      fullName: _fullName.text.trim(),
      email: _email.text.trim(),
      contactNumber: _contact.text.trim(),
      dateOfBirth: _parseDob(_dob.text),
      homeAddress: _homeAddress.text.trim(),
      emergencyContactNumber: _emergencyContact.text.trim(),
      emergencyContactAddress: _emergencyAddress.text.trim(),
      socialMediaLinks: _socialLinks.text.trim(),
      profileImageBytes: _imageBytes,
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
  }

  void _simulatePickPhoto() {
    // TODO(backend/storage): integrate image_picker + upload endpoint.
    // For demo, show a snackbar instead of assigning invalid image bytes.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profile picture upload will connect to backend storage.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const KnrHeader(title: 'Edit Profile', showBack: true),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: const Color(0xFFE8F0FA),
                  backgroundImage:
                      _imageBytes != null ? MemoryImage(_imageBytes!) : null,
                  child: _imageBytes == null
                      ? const Icon(Icons.person,
                          size: 48, color: Color(0xFF0F4E91))
                      : null,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: KnrColors.primary,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      icon: const Icon(Icons.camera_alt,
                          size: 16, color: Colors.white),
                      onPressed: _simulatePickPhoto,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _simulatePickPhoto,
            child: const Text('Change Profile Picture'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _fullName,
            decoration: const InputDecoration(labelText: 'Full Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _dob,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'Date of Birth (dd-MM-yyyy)',
              hintText: 'dd-MM-yyyy',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _homeAddress,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Home Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _designation,
            enabled: false,
            decoration: const InputDecoration(
              labelText: 'Designation (Set by Superior — Non-editable)',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Contact Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emergencyContact,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
                labelText: 'Emergency Contact Number'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emergencyAddress,
            maxLines: 2,
            decoration: const InputDecoration(
                labelText: 'Emergency Contact Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _socialLinks,
            decoration: const InputDecoration(
              labelText: 'Social Media Links (optional)',
              helperText: 'Not mandatory',
            ),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _save,
            child: const Text('SAVE PROFILE'),
          ),
        ],
      ),
    );
  }
}